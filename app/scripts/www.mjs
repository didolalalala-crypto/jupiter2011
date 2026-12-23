// copy the web app into www/, the folder the native shell packs (its own offline worker and notes stay out)
import { cpSync, mkdirSync } from 'node:fs';
const skip = /(^|\/)(sw\.js|README\.md|manifest\.webmanifest|face_landmarker\.task|icon-mask\.png)$/;
mkdirSync('www', { recursive: true });
cpSync('../tan', 'www', { recursive: true, filter: s => !skip.test(s) });
