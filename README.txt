Pharo Fruit v3
==============

How to run (Windows)
  Double-click "Start Pharo Fruit.bat".
  Your browser opens http://localhost:3001 automatically.
  Close the black window to stop the site.

Other systems
  From this folder run:  python3 -m http.server 3001
  then open http://localhost:3001

Note: open the site through the local server, not by double-clicking index.html,
because the page loads the 3D models with a web request that browsers block for local files.
An internet connection is needed for the 3D library (three.js), Google Fonts and the intro video.

Files
  index.html                    the whole page
  product.glb.txt               Pharofruit 3D model (base64 copy the page loads)
  pharocola.glb.txt             Pharo Cola 3D model (base64 copy the page loads)
  product.glb, pharocola.glb    the original 3D models, unchanged
  img/                          wordmark, Pharo Pharma logo, pack photos and their masks
  Start Pharo Fruit.bat, serve.ps1   one-click local server on port 3001
