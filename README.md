<p align="center">
  <img src="SoundConsole/Assets.xcassets/AppIcon.appiconset/soundconsole%207.png" width="128" alt="Sound Console icon">
</p>

<h1 align="center">Sound Console</h1>

A small mixing console for macOS processes

Sound Console is an utility app that lets you arrange and play with the apps that output sound in your mac. 

My brother told me he missed the volume mixer from his windows desktop.

so,



By **hachi/vibware**.

- **menu bar.** click the speaker icon to open the console.
- **lists.** apps show up when they start playing and stay on the console after they stop.**
- app volume.** the sliders
- **I am taking** logic's Solo and Mute. Double click **S** to solo a channel exclusively.
- **Saved sessions.** save your mix as a preset.
- **Outputs and pan.** pick where each app plays and on which side.
- **Drag to reorder.** open apps by their icon or name.

And later:

- **Click.** to bring it to the front on your display.

## Why it asks to record audio

Sound Console ultimately intercepts and modifies other apps' sound output. Nothing is ever recorded or saved, and u can check, but constant single-use recording is used.

## 🫵🏼🦉 [Get Sound Console](https://github.com/Hachinijuu/sound-console/raw/main/Build/SoundConsole.dmg)

For macOS 15 or later. Installing takes about a minute: see [Install](#install) below.

## Install

1. **Download** [SoundConsole.dmg](https://github.com/Hachinijuu/sound-console/raw/main/Build/SoundConsole.dmg). It goes to your **Downloads** folder.
2. **Double-click** `SoundConsole.dmg` to open it.
3. In the window that appears, **drag the Sound Console icon onto the Applications folder**.
4. Open your **Applications** folder and double-click **Sound Console**.
5. macOS will show you a message saying it can't check the app.
   - Open **System Settings → Privacy & Security**.
   - Scroll down to the message about Sound Console and click **Open Anyway**.
   - You only need to do this once.
6. Look for the **speaker icon in the menu bar** at the top of your screen. That's Sound Console. Click it. It's meant to replace the otherwise OS speaker icon
7. The first time you mute an app or turn it down, macOS asks for permission to record system audio. Click **Allow**. That's how Sound Console reaches other apps' sound. Nothing is ever recorded or saved.

## License

Copyright (c) 2026 sam kut. All rights reserved. See [LICENSE](LICENSE).

The source is public so you can see exactly what Sound Console does with your audio. You're welcome to read it, but not to copy, modify, build or redistribute it. To use Sound Console, [download the DMG](https://github.com/Hachinijuu/sound-console/raw/main/Build/SoundConsole.dmg).
