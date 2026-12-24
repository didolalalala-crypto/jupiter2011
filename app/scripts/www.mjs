// Copy the web app into www/, the folder the native shell packs. Its offline worker and notes stay out, and so do the big voice files:
// the app fetches a coach's voice from this repository when that coach is chosen (js/sound.js), and carries only the first questions (ask) and everyone's first words (intro).
import { cpSync, mkdirSync, readFileSync } from 'node:fs';
const skip = /(^|\/)(sw\.js|README\.md|manifest\.webmanifest|face_landmarker\.task|icon-mask\.png|live|voice\/(?!intro|ask|swap)[\w-]+\.mp3)$/;
mkdirSync('www', { recursive: true });
cpSync('../tan', 'www', { recursive: true, filter: s => !skip.test(s) });
if (!JSON.parse(readFileSync('www/voice/index.json', 'utf8'))._from) throw new Error('tan/voice/index.json does not say where the voices are: see tools/voices/index.py');
