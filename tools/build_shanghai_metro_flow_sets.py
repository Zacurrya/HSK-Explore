#!/usr/bin/env python3
"""Editor-only mesh authoring for the Longyang hall and paid transfer."""
from pathlib import Path
from build_shanghai_metro_architecture import Set

ROOT = Path(__file__).resolve().parents[1]
ARRIVAL = ROOT / "scenes/chapter_01_arrival/parts"
SHANGHAI = ROOT / "scenes/chapter_02_shanghai/parts"


def stairs(b, x, end, band, title):
    b(title+"Void",x,100,119,134,7,-7,"233847")
    b(title+"Header",x,42,124,20,17,11,"30414b")
    b(title+"Stripe",x,51,121,3,15,19,band)
    for i in range(11):
        b(title+"Tread"+str(i),x,end-i*6,112-2*i,7,17,8-2*i,"647783" if i%2 else "8e9c9d")
        b(title+"Lip"+str(i),x,end-i*6+2,112-2*i,2,15,10-2*i,"3f565e")
    for side in (-1,1):
        b(title+"Jamb"+str(side),x+62*side,106,10,118,22,14,"899996")
        b(title+"Handrail"+str(side),x+48*side,115,5,72,7,23,"b4c3c3",pitch=18,roll=side*5)


def ticket_hall():
    s=Set(height=192); b=s.box
    b("ConcourseWall",320,96,693,212,25,-29,"849c97")
    b("StoneLower",320,153,692,84,17,-9,"a8b3a6")
    b("UpperCladding",320,89,691,69,13,-12,"9daea3")
    for x in range(10,651,40):
        b("WallJoint"+str(x),x,121,2,140,8,-3,"929f9b")
    for x in (29,175,472,634):
        b("ConcretePier"+str(x),x,113,17,167,23,10,"c3cbbc")
        b("PierSide"+str(x),x+7,112,4,168,24,15,"738684")
    b("Skirting",320,184,689,12,23,9,"657b77")
    b("MaglevTransferStrip",320,28,689,9,23,8,"517076")
    b("LineTwoStrip",320,40,689,5,22,9,"8bad60")
    b("CeilingSoffit",320,10,684,26,57,18,"4d686b")
    for x in (51,160,270,380,490,600):
        b("Recess"+str(x),x,10,91,9,33,49,"354e55")
        b("WhiteStrip"+str(x),x,10,84,3,28,60,"cfddd5")
    stairs(b,548,180,"8baf65","WestboundStairs")
    s.save("LongyangTicketHall",ARRIVAL/"longyang_ticket_hall_wall.tscn")


def paid_transfer():
    s=Set(height=192); b=s.box
    b("CorridorBehind",320,92,689,210,33,-41,"9ba8a7")
    b("WhiteEnamelPanelling",320,105,690,140,16,-23,"bec7bf")
    for x in range(32,657,40):
        b("PanelJoint"+str(x),x,103,2,145,10,-10,"9eafac")
    b("FloorSkirting",320,185,690,15,31,7,"687b84")
    b("CeilingStructure",320,16,690,39,59,9,"586a78")
    b("LineTenStripe",320,151,690,8,22,3,"a78abf")
    b("LineTenStripeShade",320,157,690,2,23,6,"7c6e96")
    for x in (0,128,272,430,637):
        b("TunnelRib"+str(x),x,92,20,190,26,11,"a5b3b4")
        b("TunnelRibSide"+str(x),x+8,91,6,192,27,16,"738590")
    for x in (67,192,336,485,605):
        b("CeilingSlot"+str(x),x,15,104,10,29,25,"394e5f")
        b("CeilingLight"+str(x),x,15,94,4,26,31,"d8ded7")
    b("TransferFromRecess",69,117,101,139,12,-4,"435865")
    b("TransferFromInner",68,126,76,124,10,6,"718791")
    b("TransferFromFascia",70,60,104,23,24,23,"2d4660")
    b("TransferLineTwoBand",69,75,90,4,21,23,"88af5c")
    stairs(b,551,182,"a68bbf","LineTenStairs")
    s.save("EastNanjingPaidTransferWall",SHANGHAI/"east_nanjing_paid_transfer_wall.tscn")


def ticket_machine():
    s=Set(height=84,transparent=True,width=56,shrink=1); b=s.box
    b("KioskShadow",28,78,55,7,25,-12,"334854")
    b("PedestalFoot",28,76,54,9,18,2,"607383")
    b("BrushedBody",28,42,49,69,23,1,"8c99a4")
    b("SideTrim",49,41,6,68,24,7,"617687")
    b("SealedTop",27,8,51,12,26,3,"a3b3b5",pitch=-12)
    b("FrontBezel",27,25,39,25,8,13,"263a4a")
    b("TicketTouchscreen",27,24,31,17,8,16,"507d8c")
    for y,w in ((20,22),(24,15),(28,21)):
        b("ScreenMenu"+str(y),26,y,w,2,6,20,"b2d7d6")
    b("QrCameraWindow",41,45,9,10,7,17,"344d5a",pitch=-7)
    b("ContactlessSquare",14,44,8,9,7,18,"688a90")
    b("PaymentIndicator",14,42,5,2,6,21,"9bddb7")
    b("TicketOutput",27,56,27,8,8,15,"354b5a")
    b("PrintedTicket",26,56,14,3,4,19,"dedac2")
    b("ServiceDoor",27,68,32,12,7,13,"748995")
    b("ServiceDoorGrip",39,65,4,2,6,17,"4e6174")
    s.save("StationTicketKiosk",ROOT/"scenes/shared/station_ticket_kiosk.tscn")


if __name__ == "__main__":
    ticket_hall()
    paid_transfer()
    ticket_machine()
