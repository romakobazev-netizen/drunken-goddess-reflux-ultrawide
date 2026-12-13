# Drunken Goddess Reflux Ultrawide Fix

A UE4SS mod for the Steam release of **Drunken Goddess Reflux** (PUKEY GODDESS SHOT TRICK, App ID 4150720). It opens up the camera during exploration and rounds, fits the decorative frame to the window in the title menu and during rounds, and keeps the round choices clear of the center panel. The opening, title video and fullscreen event videos fill the viewport with centered cropping and keep their original proportions.

## Mod 1.0.6

On displays narrower than 16:9, the sip stays horizontally centered and meets the bottom edge of the viewport.

The frame baked into player skill videos, including the lighter and soul animations, now reaches the viewport edges. The center of these clips keeps its original scale, with the extra space absorbed near the sides. The hand reaches the right edge while holding up the glass and toasting. The sip uses its original center position. Check Status stays inside the round frame, and the menu button with the Esc prompt keeps its original gap from the frame's inner edge. Restart the game after replacing the mod files so UE4SS loads the new script.

## Install

1. Close the game. If you do not already have UE4SS 4.0.0, install it. Put `dwmapi.dll` and the `ue4ss` directory beside `PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping.exe`, under `PUKEY_GODDESS_SHOT_TRICK/Binaries/Win64`. The mod uses the UE4SS loader and works with the core loader files. [UE4SS 4.0.0 release](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0).
2. Extract this archive into that same `Win64` folder. Merge the `ue4ss` directory. The mod file should end up at `ue4ss/Mods/DrunkenGoddessUltrawide/Scripts/main.lua`.
3. For Steam on Linux or Steam Deck with Proton, set the game's launch options to `WINEDLLOVERRIDES="dwmapi=n,b" %command%`. On Windows, use the normal launch options. Start the game and select the display's native resolution or borderless mode.

To uninstall, close the game and remove `ue4ss/Mods/DrunkenGoddessUltrawide`. Remove the loader and the Proton launch option only if nothing else uses them. If you tried an older executable patch, restore the original shipping executable before using this mod.

The archive contains Lua source and documentation. It installs alongside the original game files. Video cropping uses actual viewport dimensions, with no preset list of resolutions. At wider ratios it crops the top and bottom of the source. At narrower ratios it crops the sides. Titles baked into a video can fall outside the visible area at extreme ratios.

Tested with Steam build 27263398 (game 1.0.1) with UE4SS 4.0.0 and Proton 11 at 3440×1440. Crop geometry was additionally tested for 4:3, 16:10, 16:9, 32:9 and portrait. These checks do not verify every screen or video on those displays.

## Установка

1. Закройте игру. Установите UE4SS 4.0.0 в `PUKEY_GODDESS_SHOT_TRICK/Binaries/Win64`, рядом с `PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping.exe`. Для фикса достаточно загрузчика. [Релиз UE4SS 4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0).
2. Распакуйте этот архив в ту же папку `Win64` и объедините каталоги `ue4ss`. Путь до скрипта внутри `Win64` должен быть `ue4ss/Mods/DrunkenGoddessUltrawide/Scripts/main.lua`.
3. Для Linux и Steam Deck с Proton укажите в параметрах запуска Steam `WINEDLLOVERRIDES="dwmapi=n,b" %command%`. Запустите игру и выберите родное разрешение экрана или полноэкранный режим без рамки.

Для удаления закройте игру и удалите папку `ue4ss/Mods/DrunkenGoddessUltrawide`. Если раньше применяли патч EXE, сначала восстановите оригинальный файл через проверку целостности в Steam.

Мод убирает ограничение камеры при ходьбе и в раундах, подгоняет рамку главного меню и игровых экранов и заполняет экран видеозаставками без растягивания. Видео кадрируется по центру. На очень широких или узких экранах часть ролика и встроенных в него надписей может оказаться за краями.

Рамка внутри видео трюков, включая зажигалку и анимацию с душой, доходит до краёв экрана. Центр этих роликов сохраняет исходный масштаб, а участки у краёв подстраиваются под формат экрана. Рука с рюмкой примыкает к правому краю при тосте. В версии 1.0.6 глоток на экранах уже 16:9 остаётся по центру по горизонтали и примыкает к нижнему краю. Кнопка «Проверить состояние» целиком помещается в рамку, а кнопка меню с Esc сохраняет исходный отступ. После обновления мода перезапустите игру.
