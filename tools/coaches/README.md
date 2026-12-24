# The six coaches

They are sculpted in `tan/js/sculpt.js` when the app needs them; nothing is downloaded and no model file is involved. `FORM` holds their measures, `sculpt` their clothes, `sculptHead` hair and everything on the head, `Face3` the eyes and the mouth. Colors come from `LOOKS` in `tan/js/figure.js`, the same as in the drawn icons.

`tan/js/three.js` is three.js (MIT), cut down to what is used:

    npm install three esbuild
    npx esbuild tools/coaches/three.mjs --bundle --minify --format=iife --global-name=T3 --outfile=tan/js/three.js
