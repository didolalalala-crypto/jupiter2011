# DidIt!

A morning routine and daytime break coach. Plain web app, no build step; the same files are packed as a phone app in [`../app`](../app). The folder keeps its first name, Tan, Turkish for dawn.

To run it: `python3 -m http.server` in the repository root, then `http://localhost:8000/tan/`.

| File | What is in it |
|---|---|
| `js/i18n.js`, `js/tr.js` | English is the source language (`_t('…')`); `tr.js` holds the Turkish for each English text |
| `js/data.js` | Affirmations, prayers, movements, face massage paths, breathing, shower, the steps of a morning and their times |
| `js/phrases.js` | Daily language lessons in six languages |
| `js/coaches.js` | The six coaches: character, lines, AI instructions, and how each slowly changes with the person (`Bond`) |
| `js/sound.js`, `voice/` | Sounds, endless music, and the voices: one MP3 of recorded lines per coach, in English and Turkish, plus the lessons. The phone app carries only the small packs (`ask*` the first questions, `intro*` everyone's first words, `swap*` moves shown in place of others) and fetches the rest when a coach is chosen |
| `js/live.js`, `js/live-worker.js` | The coaches' own voices for what the AI writes, made on the device: an optional download on claude.ai |
| `js/streak.js` | Mornings in a row by the person's own promise, and what a streak lets the coach wear |
| `js/sculpt.js` | The coaches in three dimensions: bodies made of quads, dressed from the start, and faces that look, blink and talk |
| `js/actor.js`, `js/three.js` | Turns `MOVES` into joints and draws the coaches with three.js |
| `js/moves.js` | What the coaches do (`MOVES`), written flat as seen from the front or the side |
| `js/figure.js`, `js/body.js` | The same coaches as drawings: every small icon, the widgets, and browsers without WebGL (`?no3d` shows them) |
| `js/train.js` | Workouts: each coach's three sessions (`PROGRAM` in `js/data.js`), their days, rounds and rests |
| `js/sky.js` | The sky, the sun and each day's own sunrise |
| `js/listen.js` | Follows a voice through a known sentence with the microphone, on the device: loudness only, no words recognised, nothing stored or sent |
| `js/horizon.js` | Your horizon: what each finished morning adds to the land under the sky |
| `js/steps.js`, `js/player.js` | The morning steps and breaks, and what plays them |
| `js/face.js`, `mp/` | Camera and face map (MediaPipe, on the device) |
| `js/brain.js` | The AI coach (on claude.ai) and the offline answers |
| `js/native.js` | Phone voice, reminders, widget and back button in the installed app |
| `js/backup.js` | One file with everything: saved, checked and read back |
| `js/onboard.js`, `js/screens.js` | Set-up and scans; Today, Horizon, My coach, Settings, preparing tomorrow, editing the morning |

A new morning starts with four steps; the rest wait in `QUEUE` (`js/screens.js`) and are offered one at a time after every second or third finished morning. A person's own steps and order live in `S.own` and `S.order`.

A new script also goes into the list in `sw.js`, with `V` raised by one.

After changing anything a coach says in English, record again: `node tools/voices/lines.mjs > lines.json`, then `tools/voices/make.py` and `tools/voices/index.py` (their first lines say how). Push the MP3s, then run `index.py` again with that commit, so that the phone app knows where to fetch them. A line without a recording is read by the device's own voice.
