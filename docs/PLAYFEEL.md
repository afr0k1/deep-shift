# Что оживляет пещеру в Windows-оригинале

## Что проверено глазами

У [записи The Path To Power](https://www.youtube.com/watch?v=af-79sa6nQA) подтверждены название, версия PC и длительность 13:18. Доступный ряд кадров 0:00–0:40 показывает меню и вступительный ролик, а не работающий штаб. Воспроизведение участка с игровым процессом не удалось: плеер оставался на 0:00, затем сайт показал проверку доступа. Не используем эти кадры для вывода о частоте анимаций, длительности стройки или звуке.

Фактический игровой процесс просмотрен в альтернативной [записи The Path To Power на Twitch](https://www.twitch.tv/videos/868960299), [платформа PC подтверждена страницей забега](https://www.speedrun.com/lego_rock_raiders/runs/mr93x07m). Таймкоды ниже — время самого ролика:

- **0:27–0:38:** рядом со складом виден сине-белый телепорт; шахтёры уже расходятся по тёмной пещере. У левой стены белые облачка пыли и заметные отделившиеся камни, а не сплошной фоновой туман.
- **2:23–2:27:** у удалённой стены пыль и яркий предмет на полу. После возврата камеры к штабу на маршруте видны несколько отдельных шахтёров; пустая площадка выделена стойками с янтарными огнями.
- **4:10:** уже готовы светлые пути и восьмиугольная площадка. Рядом остаётся ограждённый пустой прямоугольник под строительство; в нём и рядом видны отдельные фигуры и предметы. Одновременно есть активность у склада, стройки и стен, а не только у выбранного объекта.
- **4:43–4:58:** большой контур фундамента различим даже во время яркого вертикального луча. В 4:58 игра сообщает о готовой электростанции, в 5:18 уже экран успеха. Из кадров нельзя заключить, что каждый луч относится именно к зданию: отдельно телепортируются и шахтёры. Ни точное число оставленных грузов, ни звук мы не оценивали.

Смотрели отдельно розничные кадры Windows: [Water Lot Of Fun — действующая база](https://kb.rockraidersunited.com/File:Water_Lot_Of_Fun_base.png), [доки и Rapid Rider](https://kb.rockraidersunited.com/Docks). На первом кадре одновременно читаются четыре разных вида активности: свет от наземных установок, крупный сине-фиолетовый столб телепорта, несколько шахтёров на разных участках и отдельные предметы на полу. Яркие «рабочие» участки отделены от тёмной породы, а края энергопутей читаются даже под движущимися объектами. Второй кадр подтверждает локальные огни у воды и контрастную сервисную кромку у доков. Это наблюдения по неподвижным кадрам, не измерения движения.

## Что подтверждает руководство PC

- [Стройка, стр. 55](https://www.bestoldgames.net/download/games/lego-rock-raiders/lego-rock-raiders-win-manual.pdf#page=55): шахтёры приносят материалы и размещают их на площадке; постройка появляется после доставки всех единиц. Не просто индикатор времени.
- [Мысли и задачи, стр. 45–46](https://www.bestoldgames.net/download/games/lego-rock-raiders/lego-rock-raiders-win-manual.pdf#page=45): оригинал различал, например, поиск предмета, перенос, бурение, расчистку, стройку и простой отдельными значками. Они показывают причину действия маленькой фигуры на общем плане.

## Приоритет для Deep Shift

1. **Показать работу, а не добавить скорость.** У видимой стройки считываются «подошёл с грузом → положил → уходит за следующим» и нарастающая кучка стройматериалов до последнего взноса. Выделить появление здания коротким ярким событием, отличным от фоновой подсветки.
2. **Развести позы и оснащение.** В одном широком кадре пустые руки со взмахом, удержание материала на ходу, поворот к стене с буром и приседание при сдаче не выглядят одной походкой. В проекте уже есть отдельная походка, удержание груза и позы под инструменты; улучшать читаемость между фазами, а не дублировать систему.
3. **Дать жизни читаемый масштаб.** Подсветка дороги ведёт глаз к рабочему узлу, слабый локальный свет не выедает соседнюю породу. Индикаторы «несёт / кладёт / строит» появляются на событиях и не висят постоянно. Звук шагов, работы и сдачи материала оценивать отдельно по собственной сборке, не выдавая за проверенную копию оригинала.

Проверка: одинаковый неподвижный ракурс m02 до стройки и в первые 15 секунд после заказа. По одному широкому кадру видно, кто несёт груз и к какой площадке; по короткому видео — сам момент сдачи, накопление материалов и завершение. Не ускорять экономику, не менять карту и не переносить игровые ассеты из источников.

**Укладка руды.** В обычном рейсе трёх шахтёров m02 первые пять раздельно видимых кусков теперь начинают движение в положении руды в руках и за 0,21 с ложатся на фундамент. Раньше первый кадр нового куска сразу смещался на 0,32–0,44 клетки. На остальных поставках остаются штатные групповые и финальные эффекты. Стоимость телеплощадки (8 руды), очередь, темп шахтёров и условия завершения не менялись.

**Опора при ходьбе.** В m02 измеряем смещение одной и той же опорной точки пятки или носка относительно пройденного шахтёром расстояния. На ровных прямых отрезках оно снизилось с 1,72 до 0,155 без груза и с 1,73 до 0,145 при переносе руды. Это замер нашей анимации, а не замер розничного оригинала. Отдельно проверены поворот с рудой, остановка и маршрут при 30, 60 и 120 кадрах в секунду. Скорость самого шахтёра и момент сдачи груза не менялись.

## Темп движения и бурения проверяются отдельно

- [Запись оригинальной Windows-версии, 4:12](https://www.twitch.tv/videos/868960299?t=0h4m12s): в кадрах 252,08–252,66 с два различимых шахтёра на светлых дорожках сдвигаются примерно на 11–17 экранных пикселей вдоль осей клеток длиной около 47–54 пикселей. Это грубая оценка порядка **1,6–2,8 секунды на клетку** именно в этом коротком фрагменте спидрана; наклон камеры, характер движения и исходная настройка Game Speed не дают считать это точным эталоном скорости.
- [Та же запись, 2:18](https://www.twitch.tv/videos/868960299?t=0h2m18s): в 2:18,57 уже видны высыпавшиеся предметы; около 2:23 камера уходит с участка. Начало непрерывного бурения одним шахтёром и полный цикл до разрушения на этих кадрах не измерены.
- [Руководство Windows, стр. 40](https://www.bestoldgames.net/download/games/lego-rock-raiders/lego-rock-raiders-win-manual.pdf#page=40) подтверждает, что несколько шахтёров ускоряют бурение; [стр. 47](https://www.bestoldgames.net/download/games/lego-rock-raiders/lego-rock-raiders-win-manual.pdf#page=47) отдельно описывает настройку скорости игры. Числа для материалов взяты не из этого видео: [страница о буре](https://kb.rockraidersunited.com/Rock_Raider_tools#Drill) и [справочник пород и жил](https://kb.rockraidersunited.com/Rock_types#Seams) сообщества описывают для одиночного ручного бура ориентиры около **4 с для Dirt**, **8 с для Loose Rock**, около **40 с на полную жилу** из четырёх порций; Hard и Solid таким буром не берутся. Проверять отдельно ходьбу по четырём известным клеткам и непрерывный рабочий цикл неподвижного одиночного шахтёра на разных стенах, без времени подхода и ожидания в очереди.

Отдельная проверка чистого пола не дала надёжного замера **без груза**. [0:32,44–0:36,38](https://www.twitch.tv/videos/868960299?t=0h0m32s) показывает того же шахтёра у стены в неподвижном ракурсе, но он работает на месте; к 0:37,96 камера уже ушла. [2:18,57–2:19,34](https://www.twitch.tv/videos/868960299?t=0h2m18s) показывает нескольких идущих фигур по естественному полу вдоль неподвижных камней, но их руки и ширина клетки на этом ракурсе не читаются. Поэтому оценка у серых путей не доказывает базовую скорость ненагружённого шахтёра на полу, равно как и точный коэффициент дороги.

**Water Lot Of Fun.** Полный замедленный профиль не принят: штатный сухопутный маршрут исчерпывал воздух при 12 из 15 кристаллов. Для новых прохождений замедлили только ручное бурение мягкой породы у проходов; кристаллоносные стены, перенос, техника, кислород и цели не менялись. В проверенном проходе без катера победа всё ещё заняла 44–50 реальных секунд при 1×. Маршрут с необязательным спасением занял 2:16 вместо 1:57 после трёх более долгих проходок; спасение, продолжение с 9 кристаллами в запасе и победа при 15 проверены. Старые сохранения держат тот темп, с которым были начаты.

**Water Works.** В новой вылазке два обязательных рыхлых прохода и отдельный вход разведчика бурятся вручную около 8 секунд на клетку при 1×. Кристаллоносные и рудные стены, пешее и машинное движение, кислород и карта не изменены. Сухая ветка заняла 1:53 вместо 1:40 и набрала 20 кристаллов без спасения, с примерно 75 реальными секундами воздуха при 1×. Проверено продолжение при 19/20, переезд разведчика после сохранения и сохранение прежнего темпа уже начатой вылазки.

**Erode Works.** В новых вылазках рыхлая стена вручную бурится около 8 секунд при 1×; добыча из кристаллоносных стен, ходьба, машины и лава идут в прежнем темпе. Проверенный маршрут через северные проходы остался сухим даже после того, как лава сожгла южную дорожку. Два варианта дали по 15 кристаллов на складе, никто не оказался на размываемой клетке. На одинаковом полном маршруте победа заняла около 2:51 вместо 2:25; уже начатая вылазка сохраняет исходный темп.

**Рудные и кристаллоносные стены m10–m12.** В следующих новых вылазках ручная работа по обычным ресурсным стенам занимает 4 секунды при 1×. Это решение для наших стен, не время особых многоступенчатых жил оригинала. Бурение рыхлой породы, движение, перенос, лава и кислород не менялись. В Erode Works оба маршрута сохранили 15 кристаллов на складе, а на полном проходе время выросло с 2:51 до 3:02 без смены безопасных клеток. В Water Lot Of Fun сухой путь занял 0:44–0:50 → 0:57–1:04, необязательный рейс с катером 2:16 → 2:32. В Water Works сухой путь — 1:53 → 2:10, с остатком 57,5 реальной секунды воздуха при 1×; разведчик приезжает в галерею за прежнее время. Продолжение старых вылазок сохраняет прежний профиль, незавершённое бурение и личный приказ на сбор.

### Плавные переходы рук шахтёров (v197)
- Перед изменением сверены [кадр Windows 1999, перевозка строительного элемента](https://kb.rockraidersunited.com/File:Stud_and_Raider.png) (элемент перед корпусом, обе руки поддерживают его) и [PC manual, стр. 20](https://brickshelf.com/gallery/AlphaPrime/RockRaiders/rock_raiders_pc_manual.pdf#page=20) (команды подхода к стене, бурения, подбора руды и кристалла); предыдущие наблюдения движения и стоящего у стены шахтёра в PC VOD приведены выше. Эти материалы не устанавливают точное время переходов, поэтому коэффициент 28/с — собственная визуальная интерполяция.
- До изменения движение плеч вычислялось несколькими независимыми lerp с фиксированным коэффициентом на кадр и прямыми присваиваниями при переноске/ходьбе. Теперь все штатные позы сначала задают цели, затем единый экспоненциальный переход по времени приводит оба плеча к ним. Положение руды, кристалла, батареи, строительного элемента и еды вычисляется по фактическим сглаженным кистям. При остановке затухает покачивание груза, а не обрывается вместе с маршрутом. При паузе переход не идёт. После загрузки руки соответствуют сохранённому действию. Состояние инвентаря, темп игры, бурение и доставка не изменены.
- `miner_task_pose_frontend_test.gd`: целевые позы одинаковы после 0,2 с на 30/60/120 кадрах в секунду, реальный урок T01 от подхода и бурения до подбора и доставки, груз следует реальным рукам при движении, пауза, сохранение/продолжение, точный учёт руды.

### Earthmover work poses
Before changing the arm and tipper motion, compared the retail Windows
[Loader Dozer](https://kb.rockraidersunited.com/File:Loader_Dozer_PC.png)
and [Small Transport Truck](https://kb.rockraidersunited.com/File:Small_Transport_Truck_PC.png)
screenshots, and the original PC manual pp. 69 and 73. The dozer has a separate
supported scoop, and the truck has a rear open hopper. The original timing curves
were not measured; these are authored articulated motions rather than a claim of
an exact animation reproduction. The loader curls and lifts against real rubble
layer progress, then settles using time-based damping. Truck tipping starts only
on the real delivery event, rises, holds briefly and returns on the simulation
clock. The short presentation-only cargo snapshot disappears at discharge;
moving or accepting new cargo aborts that snapshot. Neither animation changes
the delivery, work duration, mission clock, or saved inventory.

### Scout movement
Compared original Windows [Hover Scout](https://kb.rockraidersunited.com/File:Hover_Scout_PC.png),
[Tunnel Scout](https://kb.rockraidersunited.com/File:Tunnel_Scout_PC.png) and
[Tunnel Scout manual illustration](https://kb.rockraidersunited.com/File:Tunnel_Scout_manual.png)
before editing. The retail Hover Scout is a low wheelless sled; the Tunnel Scout
has a copper rotor shown in motion above the path. The original paper manual
pp. 67 and 72 describes ground reconnaissance versus flight over land/water/lava.
Exact retail animation speeds are not established. Authored presentation:
smooth lift and landing, safe visible altitude over liquid, steer banking,
frame-rate-independent rotor and jet acceleration and braking, and no movement
of those joints during pause. The crewed rotor idles, unoccupied parked craft
remain static. No simulation speed, fog, path, fuel, or save format changed.

### Watercraft movement
Reviewed the retail Windows [Rapid Rider at Docks](https://kb.rockraidersunited.com/File:Docks_and_Rapid_Rider.png),
[Cargo Carrier underway](https://kb.rockraidersunited.com/File:Cargo_Carrier_PC.png)
and [Cargo Carrier boarding](https://kb.rockraidersunited.com/File:Cargo_Carrier_boarding.png),
plus original manual p.70 and 77. Twin-hull transports, spun-up raised propellers
underway, static propellers and lowered bow ramp at the bank are visible.
No exact retail rate or transfer animation timing is claimed. Authored
distance-filtered thrust, wake, roll, pitch and steer easing, coast-down from
real movement, and brief shore-facing ramp action on actual transfer. The
rotation/height/deck/wake parameters freeze in pause; underlying water still
flows. The single dominant shader wake tracks the strongest visible real craft;
it settles when the craft stops and clears at mission restart. Stock, mission
clock, cargo ownership and ferry pathfinding unchanged; transfers remain immediate.

M19 ferry regression: the old expected timestamps (17.92 s launch and 28 s rescue)
predated the full dock clearance wait. Replayed the same route in exact v206
and this candidate: launch 20.42 s, rescue 30.50 s, victory 156.08 s and matching
stock trace. Updated only these stale expected timestamps; no route speed changed.
The visible wake now begins behind the actual hull bounds with beam-dependent
track spacing, thin broken foam trails and a restrained central wash. It uses
the existing water material, so land and undiscovered tiles never gain foam.

### M02: the physical construction rail

Compared full-size frames at [4:10–4:12 of The Path to Power on Windows](https://www.twitch.tv/videos/868960299?t=0h4m10s). Two slim yellow rails border adjacent sides of the foundation near the octagonal pad; the floor and nearby workers remain visible. These frames establish the layout, not the sound or exact deployment duration.

A miner's visible grip is now the origin of the installed rail. Its feet settle, then its beam extends along the edge; two placed sections leave the entry open. Small amber lenses mark the placed ends without lights or screen markers. A folded, carried section has unlit lenses. The hardware sound is original, generated for this interaction rather than transcribed from retail. Only an actual delivery triggers it. In M02 the existing compact mission line distinguishes installed rail count, carried pieces, paused dispatch and delivered building stock; it uses actual job data. No time, price, save schema, simulation dispatch or campaign map changed.
