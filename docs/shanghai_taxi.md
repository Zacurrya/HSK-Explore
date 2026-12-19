# Shanghai taxi presentation

The original painted taxi sprite serves the East Nanjing Road pickup,
the hotel drop-off, the optional Lujiazui ride, and the Suzhou station
rank. The Shanghai scene is all 2D. The Bund side-window illustration
ends at the same rain-streaked residential street. One transparent
foreground paints the roof lining, pillars, forward-facing driver, left-hand
steering and dashboard, both seats, and mirror housing as one viewpoint.
The original street and mirror reflection show through its cutouts; the old
street pixels are not resampled at a different scale or reconstructed. The
same clipped animated rain draws behind the cabin. Neither piece uses a 3D
viewport or mesh.

The original game plate defines the camera and glass opening. The
[Volkswagen Santana cabin](https://www.vw.com.cn/BrandCarModel.html?source=Santana)
was a proportion reference for a compact Chinese-market sedan, not a branded
model used verbatim. The rear eye-line is central, the man sits naturally
ahead of the left seatback, and the unoccupied right seatback helps show
scale; there are no fixed player hands. The new original art was generated
as a wide alpha foreground with built-in ImageGen, using the older game
plate for framing and warm wet-street lighting only. The prompt calls for
the complete cockpit with an adult driver looking forward, muted cloth,
amply open windshield and transparent glass in the mirror, with no
redrawn street, scenery or rain.

## Gameplay and editing

- The saved taxi presentation scene under Chapter 1 owns the original
  160×80 cab sprite and the residential cabin foreground.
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
for the street plate and the cabin. At the same clock tick, the windshield
test checks that the clear region is pixel-identical with the foreground on
and off; a second clock tick must show new rain.
