using UnityEngine;
using System;
using System.Linq;

namespace Nexus
{
    public sealed partial class Session
    {
        GUIStyle ink;
        static readonly Color parchment=new Color(.94f,.868f,.73f);
        static readonly Color rust=new Color(.73f,.29f,.18f);
        static readonly Color shade=new Color(.042f,.04f,.033f,.78f);
        static void Fill(Rect r,Color color,float radius=0)
        {
            GUI.DrawTexture(r,Texture2D.whiteTexture,ScaleMode.StretchToFill,true,0,color,0,radius);
        }
        void Type(Rect r,string value,int size=26,bool center=true,Color? color=null)
        {
            ink.fontSize=size;
            ink.alignment=center?TextAnchor.MiddleCenter:TextAnchor.MiddleLeft;
            ink.normal.textColor=color??parchment;
            GUI.Label(r,value,ink);
        }
        bool Button(Rect r,string value,bool selected=false)
        {
            Fill(r,selected?new Color(.4f,.16f,.11f,.79f):shade,3);
            Fill(new Rect(r.x,r.y,4,r.height),selected?parchment:rust);
            Type(r,value,24);
            if(!clicked || !r.Contains(pointer))return false;
            clicked=false;
            Sound("click",player.view.transform.position,0,0,.45f);
            return true;
        }
        void OnGUI()
        {
            if(Event.current.type!=EventType.Repaint || unit<=0)return;
            ink??=new GUIStyle(GUI.skin.label){wordWrap=true};
            Rect screen=new Rect(0,0,Screen.width,Screen.height);
            if(menu==Page.Splash || menu==Page.Result || fade>0)
                Fill(screen,new Color(.012f,.011f,.013f,menu==Page.Splash || menu==Page.Result?1:fade));
            else if(menu!=Page.None && menu!=Page.Film)Fill(screen,new Color(0,0,0,menu==Page.Home?.27f:.77f));
            var safe=Screen.safeArea;
            GUI.matrix=Matrix4x4.TRS(new Vector3(safe.xMin,Screen.height-safe.yMax,0),Quaternion.identity,new Vector3(unit,unit,1));
            var full=new Rect(0,0,width,height);
            if(menu==Page.Splash)
            {
                Type(full,"N E X U S    /    P R O D U C T I O N",37);
                Fill(new Rect(width*.5f-85,height*.5f+53,170,2),rust);
                return;
            }
            if(menu==Page.Result)
            {
                Type(full,caption,56);
                if(Button(new Rect(width/2-130,height-121,260,65),Lex.Text("Back")))Restart();
            }
            else if(menu==Page.None || menu==Page.Film)
            {
                if(playing)HUD();
                else Type(full,caption,57);
            }
            else if(menu==Page.Home)
            {
                float x=width*.083f;
                Type(new Rect(x,41,650,88),"GRANDPA",78,false);
                Type(new Rect(x+7,123,620,43),"N O    E S C A P E",28,false,rust);
                string[] names={"Play","Continue","Difficulty","Settings","How to play","Extras","Credits","Exit"};
                for(int i=0;i<8;i++)
                {
                    if(i==1 && !Journal.Exists){Type(new Rect(x+6,252,356,53),Lex.Text("No save"),20,true,Color.gray);continue;}
                    if(!Button(new Rect(x+6,192+i*60,356,53),Lex.Text(names[i]),i==0))continue;
                    switch(i)
                    {
                        case 0:Begin(false);return;
                        case 1:Begin(true);return;
                        case 2:menu=Page.Difficulty;break;
                        case 3:menu=Page.Settings;break;
                        case 4:menu=Page.Help;break;
                        case 5:menu=Page.Extras;break;
                        case 6:menu=Page.Credits;break;
                        case 7:
#if UNITY_EDITOR
                            UnityEditor.EditorApplication.isPlaying=false;
#else
                            Application.Quit();
#endif
                            break;
                    }
                }
                Type(new Rect(width-390,height-67,358,38),"NEXUS PRODUCTION   /   0.2.0",18);
            }
            else if(menu==Page.Pause)
            {
                if(Button(new Rect(width/2-163,170,326,75),Lex.Text("Resume")))Resume();
                if(Button(new Rect(width/2-163,265,326,75),Lex.Text("Settings")))menu=Page.Settings;
                if(Button(new Rect(width/2-163,360,326,75),Lex.Text("Save & menu"))){Save();Restart();}
                Type(new Rect(50,480,width-100,93),Clues(),26);
            }
            else
            {
                float x=width/2;
                if(Button(new Rect(42,38,194,61),Lex.Text("Back")))
                {
                    if(menu==Page.Code)Resume();else menu=paused?Page.Pause:Page.Home;
                    return;
                }
                switch(menu)
                {
                    case Page.Difficulty:
                        for(int i=0;i<6;i++)
                            if(Button(new Rect(x-202,96+i*86,404,70),Lex.Text(((Level)i).ToString()),options.level==(Level)i))
                            {options.level=(Level)i;state.level=options.level;Apply();}
                        break;
                    case Page.Settings:Preferences();break;
                    case Page.Help:
                        Type(new Rect(x-455,118,910,height-210),Lex.ru?
                            "Слева движение, справа обзор. Присядьте, чтобы снизить шум. Можно нести один предмет. Наведитесь на замок и примените подходящий предмет.\n\nКоды остаются в меню паузы. Бросьте камень, чтобы отвлечь смотрителя. Прячьтесь, пока он вас не видит. В детской спрятан шестой день.\n\nWASD  /  Shift  /  C  /  E  /  Q  /  F  /  Esc":
                            "Move on the left and look on the right. Crouch for quieter steps. Carry one object. Aim at a lock and use a matching item.\n\nCheck pause for codes. Throw a stone to distract the keeper. Hide when out of sight. The nursery holds a sixth day.\n\nWASD  /  Shift  /  C  /  E  /  Q  /  F  /  Esc",31);
                        break;
                    case Page.Credits:Type(full,"NEXUS PRODUCTION\n\nGRANDPA   /   NO ESCAPE\n\nAshwick     •     0.2.0",38);break;
                    case Page.Extras:
                        int row=0;
                        foreach(var route in new[]{Site.Front,Site.Car,Site.Tunnel,Site.Gate})
                        {
                            Type(new Rect(x-473,146+row*119,950,40),Lex.Text(route.ToString()),31,true,rust);
                            Type(new Rect(x-500,187+row++*119,1000,64),string.Join("   /   ",Progress.Needs[route].Select(Lex.Item)),25);
                        }
                        break;
                    case Page.Code:
                        Type(new Rect(x-350,26,700,74),digits.PadRight(4,'_'),44);
                        for(int i=0;i<12;i++)
                        {
                            string key=i==9?"←":i==10?"0":i==11?"OK":(i+1).ToString();
                            if(!Button(new Rect(x-178+i%3*123,124+i/3*107,112,95),key))continue;
                            if(i==9)digits=digits.Length>0?digits.Substring(0,digits.Length-1):"";
                            else if(i!=11){if(digits.Length<4)digits+=key;}
                            else
                            {
                                bool safeCode=lockTarget.site==Site.Safe;
                                if(digits!=state.Code(safeCode)){digits="";Hint(Lex.Text("Wrong code"));return;}
                                if(safeCode)state.safeEntered=true;else state.codeEntered=true;
                                Resume();Save();lockTarget.Use(player);return;
                            }
                        }
                        Type(new Rect(x-500,582,1000,70),Clues(),24);
                        break;
                }
            }
            if(Time.time<messageUntil && fade==0)Type(new Rect(width*.5f-420,height-96,840,55),message,27);
        }
        string Clues()
        {
            return (state.Has(Relic.Note)?Lex.Text("Front")+"  "+state.Code(false):"")+"    "+
                (state.Has(Relic.SafeCode)?Lex.Text("Safe")+"  "+state.Code(true):"");
        }
        void Preferences()
        {
            int row=0;
            bool Select(string title,string value)
            {
                int i=row++;
                return Button(new Rect(width*.5f-483+491*(i%2),123+i/2*78,471,64),Lex.Text(title)+"   /   "+value);
            }
            string Flag(bool b)=>Lex.Text(b?"On":"Off");
            float Cycle(float value,float step,float min,float max)=>value+step>max+.001f?min:value+step;
            string[] grade={"Low","Medium","High","Ultra"};
            bool changed=true;
            if(Select("Quality",Lex.Text(grade[options.preset])))
            {
                options.preset=(options.preset+1)%4;
                options.scale=.7f+options.preset*.1f;
                options.shadows=options.textures=Math.Min(2,options.preset);
            }
            else if(Select("Render",options.scale.ToString("P0")))options.scale=Cycle(options.scale,.05f,.6f,1);
            else if(Select("FPS",options.fps.ToString()))options.fps=options.fps%120+30;
            else if(Select("Textures",Lex.Text(grade[options.textures])))options.textures=(options.textures+1)%3;
            else if(Select("Shadows",Lex.Text(grade[options.shadows])))options.shadows=(options.shadows+1)%3;
            else if(Select("Sensitivity",options.sensitivity.ToString("F1")))options.sensitivity=Cycle(options.sensitivity,.2f,.4f,2);
            else if(Select("Buttons",options.size.ToString("P0")))options.size=Cycle(options.size,.1f,.8f,1.4f);
            else if(Select("Music",options.music.ToString("P0")))options.music=Cycle(options.music,.1f,0,1);
            else if(Select("Effects",options.effects.ToString("P0")))options.effects=Cycle(options.effects,.1f,0,1);
            else if(Select("Language",options.ru?"Русский":"English"))options.ru=!options.ru;
            else if(Select("Vibration",Flag(options.vibration)))options.vibration=!options.vibration;
            else if(Select("Gentle scares",Flag(options.soft)))options.soft=!options.soft;
            else changed=false;
            if(changed)Apply();
        }
        void HUD()
        {
            var c=new Vector2(width/2,height/2);
            Fill(new Rect(c.x-3,c.y-3,6,6),parchment,3);
            Type(new Rect(c.x-350,c.y+34,700,54),player.prompt,25);
            Type(new Rect(33,23,460,53),Lex.Text("Day")+" "+state.day+(player.item?"   /   "+Lex.Item(player.item.id):""),25,false);
            if(!Application.isMobilePlatform && UnityEngine.InputSystem.Touchscreen.current==null)return;
            if(!player.hidden)
            {
                Fill(new Rect(stickCenter.x-114,stickCenter.y-114,228,228),new Color(.8f,.74f,.68f,.16f),114);
                var thumb=stickCenter+Vector2.Scale(axis,new Vector2(82,-82));
                Fill(new Rect(thumb.x-42,thumb.y-42,84,84),new Color(.95f,.85f,.78f,.57f),42);
            }
            string[] labels={player.hidden?"Leave":"Use","Crouch","Throw","Run","Place","II"};
            for(int i=0;i<6;i++)
            {
                if(player.hidden && i>0 && i<5 || !player.item && (i==2 || i==4))continue;
                Fill(buttons[i],i==0?new Color(.43f,.19f,.14f,.74f):shade,buttons[i].width*.5f);
                Type(buttons[i],Lex.Text(labels[i]),Mathf.RoundToInt(19*options.size));
            }
        }
    }
}
