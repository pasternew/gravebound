# Gravebound

Одиночная 2D Action RPG с забегами против орд. Движок Godot 4, язык GDScript. Основные требования находятся в `тз.txt`, последовательность этапов в `план работы.txt`. Читать в UTF-8. При возобновлении работы начать с последней записи в `PROGRESS.md`, затем сверить `ROADMAP.md`, `BUGS.md`, `ARCHITECTURE.md`, исходное ТЗ и план. Указания пользователя задают текущий приоритет. Исторические записи о старых версиях могут расходиться с кодом.

## Запуск в PowerShell

Работать из корня с `project.godot`. Проверенная версия — Godot 4.8 stable Steam, OpenGL Compatibility. Версия файла в Git до локального пересохранения редактором — 4.4. Игре не нужны npm, Python или сетевой сервис. MCP Godot можно проверить вызовом `get_godot_version`. Для воспроизводимых прогонов удобнее CLI.

```powershell
# В старом процессе после установки инструментов обновить PATH только в текущем окне
$env:Path = [Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [Environment]::GetEnvironmentVariable("Path","User") + ";" + $env:Path
Get-Command godot, git, python, node, npm.cmd
$godot = 'D:\SteamLibrary\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe'
& $godot --version | Out-Host
& $godot --headless --path . --import --log-file .\import-check.log | Out-Host
& $godot --path . --log-file .\play.log
```

При другой установке заменить путь на локальный исполняемый файл Godot 4. Если команда `godot` уже доступна, можно использовать её. После импорта проверить `git status`, включая изменения редактора в `project.godot`, UID и файлы импорта.

## Проверки

```powershell
foreach ($suite in 'boot','combat','conditions','embers','telegraphs','hud','sigils','summons','loot_art','world_showcase','invocations','advancement','tempering','saving') {
    $log = ".\verify-$suite.log"
    & $godot --headless --path . --fixed-fps 60 --log-file $log --script "res://tests/$suite.gd" | Out-Host
    if ($LASTEXITCODE -ne 0 -or (Select-String -Path $log -Pattern 'ERROR|FAIL |WARNING:')) { throw $suite }
}
& $godot --headless --path . --fixed-fps 60 --script res://tests/arsenal.gd -- --all --dressed | Out-Host
& $godot --headless --path . --fixed-fps 60 --script res://tests/journey.gd -- --dressed --contract | Out-Host
& $godot --headless --path . --fixed-fps 60 --script res://tests/forest.gd -- --dressed --contract | Out-Host
& $godot --path . --resolution 1280x720 --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://tests/embers.gd -- --frames | Out-Host
& $godot --path . --resolution 1280x720 --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://tests/arsenal.gd -- --all --dressed --full-fx | Out-Host
& $godot --path . --resolution 1280x720 --disable-vsync --audio-driver Dummy --fixed-fps 60 --script res://tests/world_showcase.gd -- --frames --dressed | Out-Host
ffmpeg -v error -n -framerate 30 -i captures/world_%04d.png -frames:v 968 -vf scale=1280:720:flags=neighbor -an -c:v libx264 -preset veryfast -crf 15 -pix_fmt yuv420p -movflags +faststart captures/Gravebound-world.mp4
& $godot --path . --resolution 1920x1080 --fullscreen --disable-vsync --audio-driver Dummy --script res://tests/crowd.gd -- --horde | Out-Host
```

Проверять итоговые строки и лог целиком. Godot иногда завершает процесс с кодом 0 после ошибки скрипта. Для снимков других сценариев убрать `--headless`, использовать параметры графического запуска выше без `--frames`. Изображения попадают в `captures/` на игровом холсте 640×360. Тест нагрузки запускать отдельно, без фиксированного FPS, сверять фактический размер окна в BENCH. Dummy отключает слышимый звук. Автотесты используют отдельный SceneTree, сценарные профили или отключённую запись. Не тестировать порчу данных на пользовательском профиле.

Для видео проверить число кадров по итоговой строке World showcase перед сборкой. Флаг --frames перезаписывает предыдущую нумерованную последовательность. FFmpeg с -n сохраняет существующий MP4, для нового дубля указать другое имя. Видео и снимки не входят в Git.

## Где что находится

- `game/main.tscn` и `game/main.gd` создают игру, связывают мир, профили, паузу и интерфейсы. `game/channel.gd` отвечает за необязательный чат.
- `world/court.tscn` и `world/court.gd` переключают убежище, двор, погост, лес и регионы. `world/follow.gd` управляет камерой. Координаты актёров соответствуют стопам. Слой Actors сортируется по Y.
- `actors/warden.tscn`, `warden.gd`, `warden_view.gd` и `weapon_view.gd` отвечают за движение, позы, слои, хват и анимацию оружия. `components/vitals.gd` ведёт ресурсы и сигналы урона.
- `combat/fighter.gd` задаёт фазы атаки. `arsenal.gd` и `arsenal_forms.gd` описывают 30 классов и формы удара. Strike → Hitbox или Bolt → Hurtbox → Vitals. Сигнал resolved обрабатывается в Arena. Там же пул снарядов, локальная остановка, звук и тряска. `spells.gd` задаёт таймеры магии. `effects.gd` ведёт время эффектов, `wave_view.gd` рисует на земле, `embers.gd` читает атлас. Состояния и их значки в `conditions.gd`.
- `run/director.gd` управляет волнами и пулом врагов. Проверять поколения переиспользованных объектов. `enemy.gd`, `broods.gd`, `lords.gd` задают приёмы, `telegraph.gd` рисует предупреждения. `frontier.gd`, `trail.gd`, `delve.gd` и `omens.gd` отвечают за территории, лес, эндгейм и события.
- `items/` содержит Resource в `data/`, каталоги, добычу, рюкзак, закалку и мифические предметы. `progression/` содержит постоянные уровни, дерево, мастерство, временные дары, хронику, профили и восстановление. Не перенумеровывать сохранённые ID и не записывать ссылки на узлы. Сохранения — `user://warden*.sav`, общие настройки — `user://preferences.json`.
- `ui/` содержит игровые экраны и HUD. `art/` хранит оригинальные атласы, окружение и `wardrobe.res`. `tools/bake_*.gd` строят ресурсы офлайн с помощью `tools/pixels.gd`. Пример пересборки — `& $godot --headless --path . --script res://tools/bake_embers.gd | Out-Host`, затем импорт. `tests/` содержит сценарии запуска и регрессии.

- За анимацию союзников отвечает `combat/summon_view.gd`, за сундуки и трофеи — `items/loot_view.gd`, за переходы и окружение — `world/threshold.gd`. Исходники атласов — `tools/bake_summons.gd`, `tools/bake_loot.gd`, `tools/bake_threshold.gd`. Запускать отдельно через --headless --script, затем выполнить --import. Общая отрисовка прогрессии находится в `ui/progression_art.gd`, 60 пиктограмм в `ui/sigils.gd` следуют порядку BOOK из `combat/spells.gd`. Отдельный `combat/sigils.gd` рисует эффекты на поле.

- Модели мини-боссов и повторных встреч задаёт `run/dynasty.gd`. Пересборка — `& $godot --headless --path . --script res://tools/bake_dynasty.gd | Out-Host`, затем --import. В `tests/dynasty.gd` проверять 50 форм, смену после побед и возврат объектов в пул. Графический запуск без --frames создаёт статические листы в captures/.

## Качество и Git

Сохранять работающие системы, контракты сигналов, формат сохранений и пользовательские правки. Не наносить урон из отрисовки. Синхронизировать контакт с активным кадром, использовать общую геометрию удара и его предупреждения. Эффекты должны останавливаться на паузе и очищаться при переходах. Учитывать F8 и лимиты массовых сцен. Пиксельная графика в тёмном фэнтези, читаемые силуэты, целочисленное масштабирование, фильтр nearest, настоящие кадры, собственные иконки. После крупных изменений запускать игру, смотреть кадры, проверять регрессии и фиксировать ограничения.

Перед работой проверить `git status -sb`, `git branch -vv`, `git log -10 --oneline` и `git remote -v`. Текущий репозиторий пользователя — `https://github.com/pasternew/gravebound.git`, ветка main. На этом ПК ему соответствует remote pasternew, исходный origin указывает на старый репозиторий PastyNew. Локальная main отстаёт. Перед переключением сравнить HEAD с pasternew/main. При следующем клонировании сверять URL независимо от имени remote. Системы вести в отдельных ветках. При ошибке владения на этом диске можно использовать `git -c safe.directory=D:/Gravebound status -sb` и такой же параметр для остальных команд. Использовать локального автора репозитория. Добавлять в индекс конкретные файлы, проверять `git diff --cached --check` и делать отдельные содержательные коммиты. Не включать архивы, логи, кэш, снимки, ключи, пароли и токены. Не переписывать историю, не применять force push. При отсутствии авторизации GitHub сообщить об этом. После проверки обновлять `PROGRESS.md` с точкой продолжения и `BUGS.md` по фактам.
