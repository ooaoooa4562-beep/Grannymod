# Состав проекта 0.2.0

Файлы в Git сгруппированы по каталогам. Для ресурсов Unity также сохранены сопутствующие файлы GUID с расширением `.meta`. Старый `index.html` удалён, сценарий сборки Android и README заменены.

## Корень проекта

- [.gitignore](.gitignore)
- [README.md](README.md)

## .github/workflows

- [android.yml](.github/workflows/android.yml)

## Assets/Audio

- [alarm.wav](Assets/Audio/alarm.wav)
- [breath.wav](Assets/Audio/breath.wav)
- [chase.wav](Assets/Audio/chase.wav)
- [click.wav](Assets/Audio/click.wav)
- [creak.wav](Assets/Audio/creak.wav)
- [door.wav](Assets/Audio/door.wav)
- [engine.wav](Assets/Audio/engine.wav)
- [glass.wav](Assets/Audio/glass.wav)
- [grass0.wav](Assets/Audio/grass0.wav)
- [grass1.wav](Assets/Audio/grass1.wav)
- [grass2.wav](Assets/Audio/grass2.wav)
- [impact.wav](Assets/Audio/impact.wav)
- [menu.wav](Assets/Audio/menu.wav)
- [rustle.wav](Assets/Audio/rustle.wav)
- [scare.wav](Assets/Audio/scare.wav)
- [snap.wav](Assets/Audio/snap.wav)
- [stone0.wav](Assets/Audio/stone0.wav)
- [stone1.wav](Assets/Audio/stone1.wav)
- [stone2.wav](Assets/Audio/stone2.wav)
- [thunder.wav](Assets/Audio/thunder.wav)
- [tick.wav](Assets/Audio/tick.wav)
- [voice.wav](Assets/Audio/voice.wav)
- [wind.wav](Assets/Audio/wind.wav)
- [wood0.wav](Assets/Audio/wood0.wav)
- [wood1.wav](Assets/Audio/wood1.wav)
- [wood2.wav](Assets/Audio/wood2.wav)

## Assets/Editor

- [AndroidBuild.cs](Assets/Editor/AndroidBuild.cs)
- [Estate.cs](Assets/Editor/Estate.cs)
- [Grounds.cs](Assets/Editor/Grounds.cs)
- [House.cs](Assets/Editor/House.cs)
- [Interiors.cs](Assets/Editor/Interiors.cs)
- [KeeperAtlas.cs](Assets/Editor/KeeperAtlas.cs)
- [Lighting.cs](Assets/Editor/Lighting.cs)
- [Nexus.Editor.asmdef](Assets/Editor/Nexus.Editor.asmdef)
- [RigBuilder.cs](Assets/Editor/RigBuilder.cs)

## Assets/Models

- [Keeper.fbx](Assets/Models/Keeper.fbx)

## Assets/Scenes

- [Studio.unity](Assets/Scenes/Studio.unity)

## Assets/Scripts

- [Nexus.asmdef](Assets/Scripts/Nexus.asmdef)

## Assets/Scripts/AI

- [Keeper.cs](Assets/Scripts/AI/Keeper.cs)

## Assets/Scripts/Audio

- [SoundBank.cs](Assets/Scripts/Audio/SoundBank.cs)
- [Soundscape.cs](Assets/Scripts/Audio/Soundscape.cs)

## Assets/Scripts/Core

- [Session.cs](Assets/Scripts/Core/Session.cs)
- [Studio.cs](Assets/Scripts/Core/Studio.cs)

## Assets/Scripts/Interaction

- [Fixture.cs](Assets/Scripts/Interaction/Fixture.cs)
- [Hazard.cs](Assets/Scripts/Interaction/Hazard.cs)
- [Movable.cs](Assets/Scripts/Interaction/Movable.cs)

## Assets/Scripts/Inventory

- [Pickup.cs](Assets/Scripts/Inventory/Pickup.cs)
- [SpawnManager.cs](Assets/Scripts/Inventory/SpawnManager.cs)

## Assets/Scripts/Player

- [Explorer.cs](Assets/Scripts/Player/Explorer.cs)

## Assets/Scripts/Puzzles

- [Progress.cs](Assets/Scripts/Puzzles/Progress.cs)

## Assets/Scripts/SaveSystem

- [Journal.cs](Assets/Scripts/SaveSystem/Journal.cs)

## Assets/Scripts/UI

- [Controls.cs](Assets/Scripts/UI/Controls.cs)
- [Interface.cs](Assets/Scripts/UI/Interface.cs)
- [Lex.cs](Assets/Scripts/UI/Lex.cs)
- [Options.cs](Assets/Scripts/UI/Options.cs)

## Assets/Scripts/World

- [Curtain.cs](Assets/Scripts/World/Curtain.cs)
- [Map.cs](Assets/Scripts/World/Map.cs)

## Assets/Tests/EditMode

- [EstateTests.cs](Assets/Tests/EditMode/EstateTests.cs)
- [Nexus.EditTests.asmdef](Assets/Tests/EditMode/Nexus.EditTests.asmdef)

## Assets/Tests/PlayMode

- [ManorTests.cs](Assets/Tests/PlayMode/ManorTests.cs)
- [Nexus.PlayTests.asmdef](Assets/Tests/PlayMode/Nexus.PlayTests.asmdef)

## Assets/Textures

- [Cloth.png](Assets/Textures/Cloth.png)
- [Glass.png](Assets/Textures/Glass.png)
- [Oak.png](Assets/Textures/Oak.png)
- [Paper.png](Assets/Textures/Paper.png)
- [Plaster.png](Assets/Textures/Plaster.png)
- [Rust.png](Assets/Textures/Rust.png)

## Packages

- [manifest.json](Packages/manifest.json)

## ProjectSettings

- [ProjectSettings.asset](ProjectSettings/ProjectSettings.asset)
- [ProjectVersion.txt](ProjectSettings/ProjectVersion.txt)

## Tools

- [meta.py](Tools/meta.py)
- [palette.py](Tools/palette.py)
- [sculpt.py](Tools/sculpt.py)
- [sign.sh](Tools/sign.sh)
- [verify_fbx.py](Tools/verify_fbx.py)

## Tools/Check

- [Logic.csproj](Tools/Check/Logic.csproj)
- [Program.cs](Tools/Check/Program.cs)

## Ресурсы, создаваемые в Unity

Команда Nexus → Generate Ashwick и метод Nexus.Editor.AndroidBuild.Run создают следующие ресурсы. Они появляются после успешного выполнения генератора.

- `Assets/Scenes/Ashwick.unity`
- `Assets/Scenes/AshwickNav.asset`
- `Assets/Scenes/Dusk.lighting`
- `Assets/Animations/Keeper.controller`
- `Assets/Models/KeeperSkin.asset`
- `Assets/Textures/Garments.asset`
- `Assets/Materials/Forward.asset`
- `Assets/Materials/Ashwick.asset`
- `Assets/Materials/Dusk.asset`
- `Assets/Materials/*.mat`
- `Assets/Prefabs/Snare.prefab`
- `Assets/Prefabs/<Relic>.prefab × 37`
- `Assets/Audio/House.mixer`
- `Assets/Audio/SoundBank.asset`
