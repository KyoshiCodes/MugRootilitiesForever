# MRF 3.9.0 live overlap review

The live client ran MRF 3.8.0. In Thunder Bluff, the test used the same partial stack of 18 Heavy Mageweave Bandages while checking each Auctionator tooltip setting independently. Both switches were restored to On because Auctionator was using account-wide preferences and the test covered one character.

| Trial | Visible result | Observed Auctionator resource change |
|---|---|---|
| Vendor price Off | Auctionator's Vendor line disappeared. The client's current stack sell price, AuctionDB's Vendor each price, Auctionator's Auction line, and MRF's full-stack value remained visible. | CPU rounded to 0.000 ms change. Memory was 9 KB above the idle baseline. |
| Auction price Off | Auctionator's Auction line disappeared. Its Vendor line and AuctionDB's current and historical auction prices remained visible. | CPU rounded to 0.000 ms change. Memory was 4 KB above the idle baseline. |

These are live point-in-time measurements. The area was busy, and the follow-ups included tooltip activity after an idle baseline. They establish tooltip coverage for the test item. Repeat a fixed workload and sample several times before drawing performance conclusions.

## Next trials by feature

| Feature | Live finding | Comparison to run |
|---|---|---|
| Auto-repair | Scrap, OneForAll and Mastercraft reported On. ElvUI and Leatrix Plus reported Off on the active character. The earlier ElvUI Player value came from a saved profile and differs from the active profile. | Choose a single repair owner with the intended personal or guild payment source. Check at a repair merchant when equipment actually needs repair. |
| Auto-junk | Scrap, OneForAll and Mastercraft reported On. MerathilisUI and Leatrix Plus reported Off. | Review Scrap marks, the OneForAll junk list and Mastercraft exceptions before choosing a single seller. Merchant transactions were outside the tooltip trial. |
| Quest item reminders | Live duplicate notices still identify Questie, MerathilisUI and WindTools. | Compare one quest with a usable item and confirm access to the button and objective before turning off another display. |
| Navigation | The recent screenshot showed one visible top-center cue in Thunder Bluff. The prior capture had overlapping route cues. | Test a route where both arrows are present and compare any external route and map-pin integrations before retiring a provider. |
| Encounter alerts | Both BigWigs and DBM families are installed. Timing overlap depends on the instance and enabled modules. | Compare the same encounter and confirm phase, interrupt and timer coverage before switching a whole family off. |

Use the Decisions tab to record the preferred provider for each tested feature. A decision note covers the current character. Configuration changes are made through the relevant addon's controls. The [visual polish brief](UI-POLISH-BRIEF.md) turns the HUD observations into a Gemini-ready design task.
