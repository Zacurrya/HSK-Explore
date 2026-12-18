# Fuxing onboard pixel art

For the actual route, rail references, learning interaction and release checks, see [the Hongqiao–Suzhou coach guide](art/hongqiao-suzhou-coach.md).

* Stage the native fixture kit with `python tools/art/express_bays.py --output /tmp/fuxing-fixtures` (Pillow). The six-cell original art study in `assets/art/props/express_coach/source/coach-studies-native.png` supplies the seat, lavatory, luggage and service furniture. Hand-authored 1× outlines, wall returns, materials, floor and narrow runner unify the three areas. Keep nearest-neighbour rendering.
* Stage the editable scenes with `python tools/art/express_bay_scenes.py --output /tmp/fuxing-scenes`; compare staged files before replacing checked-in ones. Floor, seats, actors, sliding fixtures, foreground armrests and interactions are separate, not one pasted carriage image.
* Keep the current avatar's head, face and coat. Only the trouser lap and armrest mask change the seated pose. Leave a clearly labelled aisle-side 06D, unobstructed tap targets, and consistent scale for children/adults. The attendant belongs behind the counter; the ordered tray belongs on the passenger's table.
* Each section renders the same dark neutral void outside its two interior edges. Leave it empty. The dedicated side window has its own framed view. Never add the right-hand train exterior or a rail to these overhead views.
* Compare actual gameplay frames at 640×360 and simulated 844×390. Check the far and near ends, 06D, sliding WC and luggage, ordering/grading/retries, tray delivery and the separate window shot before integrating.
