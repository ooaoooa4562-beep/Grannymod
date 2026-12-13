using System.Collections.Generic;
namespace Nexus
{
    public static class Lex
    {
        public static bool ru;
        static readonly string[] items=("—|Главный ключ|Ключ от гаража|Ключ от сарая|Ключ от сейфа|Ключ от машины|Ключ от ворот|Ключ от мастерской|Ключ от подвала|Молоток|Отвёртка|Кусачки|Гаечный ключ|Лом|Плоскогубцы|Предохранитель|Аккумулятор|Топливо|Свеча|Деталь двигателя|Шестерня|Рычаг|Рукоятка|Верёвка|Доска|Книга|Код сейфа|Левая часть картины|Правая часть картины|Медальон|Медвежонок|Фонарик|Батарейки|Камень|Металл|Игрушечный ключ|Записка|Ротор").Split('|');
        static readonly Dictionary<string,string> labels=new Dictionary<string,string>();
        static Lex()
        {
            Add("Play|Continue|Difficulty|Settings|How to play|Extras|Credits|Exit|Back|Resume|Save & menu|No save|Save failed|Day|Escaped|Bonus|Code|Done|Wrong code",
                "Играть|Продолжить|Сложность|Настройки|Как играть|Дополнительно|Авторы|Выйти|Назад|Продолжить|Сохранить и выйти|Нет сохранения|Ошибка сохранения|День|Побег|Шестой день открыт|Код|Готово|Неверный код");
            Add("Practice|Easy|Normal|Hard|Extreme|Nightmare|Low|Medium|High|Ultra|Quality|Render|Shadows|Textures|Sensitivity|Buttons|Music|Effects|Vibration|Gentle scares|On|Off",
                "Практика|Легко|Обычно|Сложно|Экстрим|Кошмар|Низкое|Среднее|Высокое|Ультра|Качество|Масштаб|Тени|Текстуры|Чувствительность|Кнопки|Музыка|Эффекты|Вибрация|Мягкие скримеры|Вкл|Выкл");
            Add("Use|Throw|Place|Crouch|Run|Leave|Push|Bed|Chest|Wardrobe|Drawer|Cabin|Curtain|Secret|Duct|Open|Television|Bell|Clock|Glass|Disarm",
                "Действие|Бросок|Положить|Сесть|Бег|Вылезти|Толкнуть|Кровать|Сундук|Шкаф|Ящик|Салон|Штора|Тайник|Воздуховод|Открыть|Телевизор|Колокол|Часы|Стекло|Обезвредить");
            Add("Workshop|Garage|Shed|Safe|Study|Vent|Well|Gallery|Nursery|Library|Loft|Fusebox|Hatch|Shutter|Alarm|Dynamo|Memorial|Front|Car|Tunnel|Gate|Garden|Balcony",
                "Мастерская|Гараж|Сарай|Сейф|Кабинет|Вентиляция|Колодец|Галерея|Детская|Библиотека|Чердак|Щиток|Люк|Створки гаража|Сигнализация|Генератор|Память|Главная дверь|Автомобиль|Тоннель|Ворота|Сад|Балкон");
            Add("Boiler|Drain|Vault|Switchgear|Dungeon|Crypt|Parlour|Dining|Kitchen|Washroom|Larder|Conservatory|Guest|Bath|Master|Archive|Boxes|Ruins|Dormitory|Ventilation|Cache",
                "Котельная|Сток|Хранилище|Щитовая|Подземелье|Склеп|Гостиная|Столовая|Кухня|Уборная|Кладовая|Зимний сад|Спальня|Ванная|Хозяин|Архив|Коробки|Руины|Спальня|Вентиляция|Тайник");
        }
        static void Add(string en,string local)
        {
            var keys=en.Split('|');var values=local.Split('|');
            for(int i=0;i<keys.Length;i++)labels[keys[i]]=values[i];
        }
        public static string Text(string key)=>ru && labels.TryGetValue(key,out var value)?value:key;
        public static string Item(Relic id)=>ru?items[(int)id]:System.Text.RegularExpressions.Regex.Replace(id.ToString(),"([a-z])([A-Z])","$1 $2");
    }
}
