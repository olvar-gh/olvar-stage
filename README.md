# Olvar Stage

Olvar Stage is a four-minute interactive keynote for [Olvar](https://github.com/olvar-gh/olvar-dashboard), the houseplant you can talk to. Present the full story or jump into the demo to find out why Sparks, your virtual plant, gets thirsty on a sunny afternoon.

**[Download the web demo](https://github.com/olvar-gh/olvar-stage/releases/download/v1.0.0/Olvar-Stage-web.zip)** · [Get the Mac app (Apple silicon)](https://github.com/olvar-gh/olvar-stage/releases/download/v1.0.0/Olvar-Stage.zip) · [Release notes](https://github.com/olvar-gh/olvar-stage/releases/tag/v1.0.0)

## Try it in your browser

All you need is **Python 3**. The demo uses sample readings and messages, so you can try it without sensors or an Olvar account.

1. Unzip `Olvar-Stage-web.zip` and open a terminal in the folder containing `index.html`.
2. Start the local server.

   ```sh
   python3 -m http.server 8080 --bind 127.0.0.1
   ```

3. [Start the keynote](http://127.0.0.1:8080/?show=1) or open the demo in [desktop](http://127.0.0.1:8080/?demo=web) or [mobile](http://127.0.0.1:8080/?demo=mobile) view.

> [!TIP]
> Open **1 new insight** to see how light affects soil moisture. Then select **+** → **Watered** → **Log watered**. Watch Sparks reply and check your care history.

## Present the keynote

Six opening slides lead into the web demo, the mobile demo, and Q&A. In the browser, both demos use the same web app at different screen sizes. The [Mac presenter](Sources/Stage) can show the native iOS app instead. This requires Xcode and an iPhone simulator with Olvar installed.

| Action | Shortcut |
| --- | --- |
| Navigate the opening slides | <kbd>←</kbd> or <kbd>→</kbd> |
| Advance during a demo | <kbd>⌘</kbd> + <kbd>Enter</kbd> on Mac, <kbd>Ctrl</kbd> + <kbd>Enter</kbd> elsewhere |
| Go back during a demo | Add <kbd>Shift</kbd> to the shortcut above |
| Exit the presentation | <kbd>Esc</kbd> |

The slides, presenter controls, [speaker notes](docs/Olvar-script.md), and [presenter guide](docs/Olvar-Guide.pdf) are in Korean.

## Build from source

Run these commands from the repository root.

<details>
<summary><strong>Browser</strong> · Node.js 22+ and Python 3</summary>

```sh
node site/build.mjs
python3 -m http.server 8080 --bind 127.0.0.1 --directory site/dist
```

Open [Olvar Stage](http://127.0.0.1:8080/). The [builder](site/build.mjs) combines the [slides](StageWeb) and [bundled web app](RehearsalWeb) without installing dependencies. The [hosted preview](https://olvar-stage.pottedflamingo64.chatgpt.site) is private to the site owner.

</details>

<details>
<summary><strong>macOS</strong> · macOS 14+ and Xcode with Swift 6.3</summary>

```sh
./script/build_and_run.sh --build
open "dist/Olvar Stage.app"
```

For the iOS demo, select your simulator in Stage and connect using the bundle ID `app.olvar.dashboard`. The [SimKit integration](Vendor/SimKit/NOTICE) depends on Xcode internals.

</details>
