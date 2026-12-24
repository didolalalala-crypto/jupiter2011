# The six coaches

`build.py` makes `tan/coach/*`: body, clothes, hair, 57 bones and a face for each coach. `tan/js/actor.js` moves and draws them.

    npm pack ara3d-data@1.4.0 && mkdir ara3d-data && tar xzf ara3d-data-1.4.0.tgz -C ara3d-data
    DATA=ara3d-data/package/assets python3 tools/coaches/build.py tan/coach            # needs numpy and Pillow
    esbuild tools/coaches/three.mjs --bundle --minify --format=iife --global-name=T3 --outfile=tan/js/three.js

- `human.py` reads the free body data and shapes a person; `coach.py` says who the six are and paints their faces; `wear.py` cuts clothes from a body; `dress.py` says who wears what.
- The small portraits `tan/coach/*-head.webp` are pictures the app took of itself (`coachShot` in `tan/js/native.js`).

The body, hair, shoes and skin come from MakeHuman (http://www.makehumancommunity.org), released as CC0 1.0 by Data Collection AB, Joel Palmius and Jonas Hauquier; the package `ara3d-data` holds it in a compact form. No program of that package is used. three.js is MIT.
