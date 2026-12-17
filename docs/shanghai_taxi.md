# Shanghai taxi presentation

The original painted taxi sprite serves the East Nanjing Road pickup,
the hotel drop-off, the optional Lujiazui ride, and the Suzhou station
rank. The Shanghai scene is all 2D. The Bund side-window illustration
ends on the same rain-streaked windshield painting. An original painted
driver layer sits forward of the back left seat and looks at the road; a
foreground mask reproduces that seat from the exact same windshield
plate. Neither the cab nor the driver uses a 3D viewport or mesh.

## Gameplay and editing

- The saved taxi presentation scene under Chapter 1 owns the original
  160×80 cab sprite, the seated portrait, and the foreground seat mask.
  The pickup gate opens at 4.1 seconds. At the hotel the cab waits three
  seconds, then drives away. The book, lesson, hotel spawn and next
  objective are unchanged.
- The optional second ride appears after the original Dongchang Road
  dialogue. Walk leaves you on foot. Taxi follows the paved lower
  pullout along its authored wheel-contact line to the existing tower
  approach. Skip arrives at the same marker without bypassing the
  tower lesson. No money or ticket is taken.
- Adjust the daytime pickup, wheel contact and drop point in
  day_lujiazui.tscn. The [municipal citywalk route](https://english.shanghai.gov.cn/en-FAQs-StudyinShanghai/20251124/9f1658ae899240d19c52784bddfed782.html)
  links the ferry landing, Lujiazui and the tower; the game compresses
  those places into one walk. The Suzhou station may still use the
  legacy RainyArrival.cab helper.

## Verify

~~~sh
godot --headless --import
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless -s tests/shanghai_taxi.gd
~~~

On a real desktop set TAXI_CAPTURE to an existing output directory.
Compare matching at the curb before and after arrival, the dialogue
with the driver and windshield in view, the hotel drop, and the
east-bank taxi on the pavement. Check the original 640×360 layout and
the fractional widescreen-phone layout. The scene uses nearest filtering
for the reference art and the seated portrait.
