using UnityEngine;
using UnityEngine.InputSystem;
using System.Collections.Generic;

namespace Nexus
{
    public sealed partial class Session
    {
        public enum Page { Splash,Home,Difficulty,Settings,Help,Extras,Credits,None,Pause,Code,Film,Result }
        public Page menu;
        bool paused,clicked;
        Vector2 pointer,axis;
        readonly Dictionary<int,int> fingers=new Dictionary<int,int>();
        readonly Rect[] buttons=new Rect[6];
        Vector2 stickCenter;
        Fixture lockTarget;
        string digits="";
        float unit;
        float width,height;
        Vector2 Local(Vector2 p)=>new Vector2(p.x-Screen.safeArea.xMin,Screen.safeArea.yMax-p.y)/unit;
        void Layout()
        {
            var safe=Screen.safeArea;
            unit=Mathf.Max(.1f,Mathf.Min(safe.width/1280,safe.height/720));
            width=safe.width/unit;height=safe.height/unit;
            float d=96*options.size;
            stickCenter=new Vector2(162,height-165);
            for(int i=0;i<5;i++)
                buttons[i]=new Rect(width-32-(i%3+1)*(d+16),height-32-(i/3+1)*(d+16),d,d);
            buttons[5]=new Rect(width-108,22,80,66);
        }
        static void CaptureMouse(bool value)
        {
            if(Application.isMobilePlatform)return;
            Cursor.lockState=value?CursorLockMode.Locked:CursorLockMode.None;
            Cursor.visible=!value;
        }
        public void Pause()
        {
            if(!playing)return;
            paused=true;playing=false;menu=Page.Pause;Time.timeScale=0;
            CaptureMouse(false);fingers.Clear();
        }
        void Resume()
        {
            Time.timeScale=1;menu=Page.None;playing=true;paused=false;
            CaptureMouse(true);fingers.Clear();
        }
        public void Keypad(Fixture fixture)
        {
            Pause();menu=Page.Code;lockTarget=fixture;digits="";
        }
        void Controls()
        {
            Layout();
            clicked=false;
            var mouse=Mouse.current;var k=Keyboard.current;
            if(mouse!=null && mouse.leftButton.wasPressedThisFrame)
            {pointer=Local(mouse.position.ReadValue());clicked=true;}
            if(k!=null && k.escapeKey.wasPressedThisFrame)
            {
                if(playing)Pause();else if(paused)Resume();
                return;
            }
            bool use=false,drop=false,place=false,duck=false,run=false;
            axis=Vector2.zero;
            Vector2 look=Vector2.zero;
            if(playing && k!=null)
            {
                axis=new Vector2((k.dKey.isPressed?1:0)-(k.aKey.isPressed?1:0),(k.wKey.isPressed?1:0)-(k.sKey.isPressed?1:0));
                run=k.leftShiftKey.isPressed;use=k.eKey.wasPressedThisFrame;drop=k.qKey.wasPressedThisFrame;
                place=k.fKey.wasPressedThisFrame;duck=k.cKey.wasPressedThisFrame;
                if(mouse!=null)look=mouse.delta.ReadValue()*.11f;
            }
            var screen=Touchscreen.current;
            if(screen!=null)foreach(var touch in screen.touches)
            {
                int id=touch.touchId.ReadValue();
                var p=Local(touch.position.ReadValue());
                bool down=touch.press.wasPressedThisFrame;
                if(down)
                {
                    pointer=p;clicked=true;
                    if(!playing)continue;
                    int role=p.x<width*.38f?7:8;
                    for(int i=0;i<=5;i++)
                    {
                        if(player.hidden && i>0 && i<5 || !player.item && (i==2 || i==4))continue;
                        if(buttons[i].Contains(p))role=i;
                    }
                    fingers[id]=role;
                }
                if(!fingers.TryGetValue(id,out int active))continue;
                if(touch.press.isPressed || down)
                    switch(active)
                    {
                        case 0:use|=down;break;
                        case 1:duck|=down;break;
                        case 2:drop|=down;break;
                        case 3:run=true;break;
                        case 4:place|=down;break;
                        case 5:if(down){Pause();clicked=false;return;}break;
                        case 7:axis=Vector2.ClampMagnitude(Vector2.Scale(p-stickCenter,new Vector2(1,-1))/92,1);break;
                        case 8:look+=touch.delta.ReadValue()*(.17f/unit);break;
                    }
                if(touch.press.wasReleasedThisFrame)fingers.Remove(id);
            }
            if(playing)player.Tick(axis,look*options.sensitivity,run,use,drop,place,duck);
        }
    }
}
