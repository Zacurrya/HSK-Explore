# Travel money draft

Let players save for a destination they choose. Finishing an optional errand, taking a bus instead of a taxi or keeping a boarding pass should visibly move that destination closer. A mistake in Chinese should cost no money.

Only the existing ticket lesson uses the fare data today. All balances, fares and rewards below are proposed game values. Verify real transport details before presenting any as travel advice.

## First evening in Shanghai

Give a new traveller ¥100 for the arrival chapter. The hotel is prepaid, and the waiter’s offer is complimentary in this fictional scene. Keep the first taxi ride and its conversation on the main route. Use that ride to introduce fare estimates before opening up route choices the next morning.

| Event | Change | Balance |
| --- | ---: | ---: |
| Start at Pudong | +¥100 | ¥100 |
| Show the boarding pass at the Maglev machine | −¥40 | ¥60 |
| Transfer to Line 2 | −¥4 | ¥56 |
| Take the story taxi | −¥24 | ¥32 |
| Help the receptionist return a lost bag the next morning | +¥12 | ¥44 |

The existing S07 exercise calculates ¥50 less ¥10. Picking ¥50 while learning gives a hint and another attempt. Charge once when a ticket is issued. If the story later lets players discard the pass, disclose the ¥10 consequence before that decision.

## Choosing where to go

In the phone map, tap a destination to compare price, time and the conversations available en route. Pin one savings goal. Show the wallet only in the phone, fare previews and receipts. Before payment, show the remaining balance and a back button.

| Proposed trip or purchase | Price | Reason to choose it |
| --- | ---: | --- |
| Walk through the neighbourhood | Free | Find optional blue conversations and errands |
| Bus across the district | ¥2 | Practise stop names and numbers |
| Metro across Shanghai | ¥4 | Reach a distant neighbourhood faster |
| Shared bike ride | ¥3 | Explore paths between stations |
| Taxi | ¥24 | Reach a time-sensitive event and practise giving directions |
| Train to Suzhou, Jiangsu | ¥40 | Open the first intercity chapter |
| Train to Hangzhou, Zhejiang | ¥75 | Save for a longer trip and a new regional story |
| Buy a bicycle | ¥180 | Unlock repeat local rides without a rental fee |

At ¥44, a bus leaves ¥42, enough for the Suzhou train. A taxi leaves ¥20. Explain the trade-off before booking. Include a prepaid return with the first trip outside Shanghai so the player can always come back.

## Earning and safety

- Offer blue side quests with visible rewards. A parcel delivery pays ¥8, returning a lost bag pays ¥12 and a longer market errand pays ¥20. Reward the outcome once. Hints, mistakes, accessibility settings and voice choice never change payment.
- A short repeatable local job can earn ¥8 once each in-game day. New days start by resting at the hotel. Walking home and resting are free. Never require real-time waiting.
- Reserve compulsory fares during the guided arrival. If an old save cannot cover one, issue a story ticket. Keep an affordable route home available throughout the game. No overdrafts or paid retries.
- For the first implementation, test the bus-versus-taxi choice and a single Suzhou goal before adding ownership, rental rules or more provinces.

## Implementation order

1. Keep fares in authored data. Use the same quote for the lesson, checkout and receipt. The current Maglev quote lives in `assets/data/chapter_01_arrival/arrival_route.json` under `maglev_fare`.
2. Add a travel save separate from vocabulary progress. Store integer fen, unique receipt IDs, owned passes and vehicles, the pinned goal and the game day. A receipt records the reason, signed amount, place and resulting balance.
3. Commit payment and the ticket together. Use one ID per purchase or quest completion. Reopening a scene, repeating a lesson or loading a checkpoint must never charge or pay twice. A failed save leaves the prior balance intact.
4. Test exact funds, insufficient funds, cancelled checkout, duplicate rewards, reloading after ticket purchase, free return travel and migration from a save without a wallet.
