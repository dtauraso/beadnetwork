# Setup from a brand-new Mac

[← README.md](README.md)

Everything below is typed into **Terminal**. To open it: press `Cmd`+`Space`,
type `Terminal`, press `Return`. You get a window where you type a command and
press `Return` to run it. Commands are shown one per line; run them in order.

Some commands ask for your Mac login password. Nothing appears on screen as you
type it — that is normal, not a frozen terminal. Type it and press `Return`.

## 1. Xcode

Install **Xcode** from the Mac App Store, then open it once and let it install
its components, including the iOS platform (the iOS Simulator comes with it). It
brings `git` and `swift` with it.

Point the command line at it:

```sh
sudo xcode-select -s /Applications/Xcode.app
```

## 2. Download the project

```sh
cd ~/Documents
git clone https://github.com/dtauraso/beadnetwork.git
cd beadnetwork
git config core.hooksPath .githooks
```

You are now inside the project folder. Later terminal sessions start back at your
home folder, so run `cd ~/Documents/beadnetwork` again to return here.

## 3. Check everything landed

```sh
swift --version
xcodebuild -version
```

Two version numbers means you are ready. Then see [EDITOR.md](EDITOR.md).
