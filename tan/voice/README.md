Recorded lines, made by `tools/voices/make.py`. Each MP3 is many short clips in a row; `index.json` says where each sentence starts and how long it is.

- `river`, `blaze`, `daphne`, `marge`, `chad`, `bestie` and the English, Spanish, Italian and French lessons: Kokoro 82M (Apache 2.0, https://github.com/hexgrad/kokoro).
- `*-tr` and the German and Turkish lessons: Supertonic 3 by Supertone (OpenRAIL-M, https://huggingface.co/Supertone/supertonic-3). Its terms ask that the speech is said to be machine made; Settings says so.

48 kbit/s mono at 24 kHz: a speech quality meter (DNSMOS) hears no difference from the raw voice, while the earlier 32 kbit/s lost everything above 8 kHz. No voice is shifted in pitch, which cost Marge a quarter of a point.

What the AI coach writes cannot be recorded beforehand. `js/live.js` offers an optional download (`tools/voices/live.py` makes it) that speaks it on the device in the same characters.
