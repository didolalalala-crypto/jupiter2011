# Sunup

A morning routine and daytime break coach. Plain web app, no build step; the same files are packed as a phone app in [`../app`](../app). The folder keeps its first name, Tan, Turkish for dawn.

To run it: `python3 -m http.server` in the repository root, then `http://localhost:8000/tan/`.

| File | What is in it |
|---|---|
| `js/i18n.js`, `js/tr.js` | English is the source language (`_t('…')`); `tr.js` holds the Turkish for each English text |
| `js/data.js` | Affirmations, prayers, movements, face massage paths, breathing, shower, the steps of a morning and their times |
| `js/phrases.js` | Daily language lessons in six languages |
| `js/coaches.js` | The four coaches: character, voice, lines and AI instructions |
| `js/figure.js` | The coaches as drawn, jointed figures and their movements (`MOVES`) |
| `js/sky.js` | The sky, the sun and each day's own sunrise |
| `js/steps.js`, `js/player.js` | The morning steps and breaks, and what plays them |
| `js/face.js`, `mp/` | Camera and face map (MediaPipe, on the device) |
| `js/brain.js` | The AI coach (on claude.ai) and the offline answers |
| `js/native.js` | Phone voice, reminders and back button in the installed app |
| `js/onboard.js`, `js/screens.js` | Set-up and scans; Today, Tomorrow, Sunrises, My coach, Settings |

A new script also goes into the list in `sw.js`, with `V` raised by one.
