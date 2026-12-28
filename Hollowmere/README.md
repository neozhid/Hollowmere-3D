# Hollowmere • Godot 4.8

Відкрийте project.godot у Godot Standard і натисніть F5. Інструкції до збірок є у корені репозиторію. У папці гри можна запустити такі перевірки після імпорту ресурсів.

- godot --headless --fixed-fps 60 -- test
- godot --headless --fixed-fps 60 -- route
- godot --headless --fixed-fps 60 -- route spans
- godot --headless --fixed-fps 60 -- route grotto
- godot --headless --fixed-fps 60 -- route chapters
- godot --headless --fixed-fps 60 -- route later

Експорт для Windows використовує пресет Windows Desktop. Для створення інсталятора покладіть звичайний рушій Godot 4.8 Standard x64 у windows/Game/Hollowmere.exe, експортуйте пакет поруч як Hollowmere.pck. Скопіюйте GODOT_LICENSE.txt і PROJECT_STATUS.md в windows. Згенеруйте піктограму командою godot --headless --script ../packaging/icon.gd, а потім запустіть ../packaging/compile.ps1. Використовуйте чисту папку збірки.

Файли DESIGN_UK.md та checkpoints описують попередні етапи розробки.
