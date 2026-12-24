# BBL|16 (2026/27) update — notes, 21 Nov 2026

**Status: NOT compiled, NOT run on a device.** Syntax-only parse: 0 error nodes. That is not a build. App Store release remains on HOLD.

Source: 2026/27 BBL Playing Conditions, 1 December 2026 ("BBL|16"), read against the app's existing BBL constants.

## Unchanged (matches the new conditions)
4.0 min/over (13.7.2.1.1) · 160 min net (App. J.1, 2 × 80 min per 12.5.1) · 15-min interval (11.2.1) · no extra time (12.6) · 20 overs, minimum 5 (13.1, 16.1.2) · bowler limits (13.8) · Appendix J.1 worksheets · powerplay/surge table (28.7.4), all rows 20 to 5 compared · reduced-innings rounding.

## CHANGED
| Item | Was (2025/26) | Now (BBL|16) | Clause |
|---|---|---|---|
| In-game over-rate finish time, full innings | 79 min | **84 min** | 12.7.1 |
| Reduced innings | (overs − 1) × 4 + 3 | **overs × 4 + 3** | 12.7.1 |
| e.g. 15 overs | 59 | **63** | |
| e.g. 10 overs | 39 | **43** | |
| Version label and PDF name | 2025/26 | 2026/27 (BBL|16, 1 Dec 2026) | |
| On-screen "2025/26" banner | shown | removed | |

## Open points
1. **Interval reduction boundary (settled by you).** BBL 11.3.3 says "after 21 minutes"; WBBL says "after 16 or more". You confirmed BBL follows the WBBL convention, so 21 minutes lost cuts the interval to 10. The app does this and the self-test now checks 20 → 15, 21 → 10, 22 → 10. The clause itself doesn't say "or more".
2. **One-over allowance, 12.8.2.6.** In reduced-overs matches the fielding side gets a 1-over allowance when over rate is calculated. 12.7.1 also says 12.8.2.6 "shall also apply on the start or recommencement of play". I show the plain overs × 4 + 3 figure and do not add 4 minutes. (13 Dec: there is no on-screen note about this in the app; earlier wording here said there would be.)

## Not checked / not changed
- BBL team and venue lists are still the 2025-26 lists. The conditions don't give them.
- The 90-second drinks break and the no-drinks rule for innings of 15 overs or fewer (11.4) are not modelled by the app.
- The BBL PCs mention an Opening Match in Chennai with its own extra-time rules (12.6, Appendix N). The app has no tile or setting for it.
- Over-rate fines and strikes (12.8.6 onwards) are not calculated.
- BBL latest-start is derived from minimum overs (5 × 4 min, a 10-min interval). (13 Dec: the BBL Almanac, 7 Dec 2026, now has a worked example, 7:40pm → 9:45pm, and the app matches it.)

## Tests
`BoundaryLineSelfTests.swift` has a new BBL group of 10 checks (the interval check now includes the 21-minute boundary). Expected values are from `verification/bbl_expectations.py`, worked from Appendix J.1 and the clause text: 30 min lost → H 33.75 → 17 overs a side; second innings 17 min lost → 16 overs (17 with 5 min early-start credit); finish times 84 / 63 / 43.

## Install
Replace the main file with `BoundaryLineRain_AuditPatched_ICC_BBL26_UNVERIFIED.swift` and the tests file with `BoundaryLineSelfTests.swift`. Both are supersets of the ICC pair. Use one `@main` only and paste into an empty file. Rename the BBL PDF `BBL Playing Conditions 2026-27.pdf` if you want it to open from the in-app library.

## Re-check, 13 Dec 2026 (branch `bbl16-conditions-check`)
Every BBL calculation was compared again with the BBL|16 PCs (1 Dec 2026) and the BBL Almanac (7 Dec 2026). No calculation differs, so no app behaviour was changed. Clauses checked: 11.2.1, 11.3.3, 12.5.1, 12.6, 12.7.1, 12.7.4.1, 13.7.2.1, 13.7.2.2, 13.8, 16.1.2, 28.7.4 (every row), Appendix J.1 sheets 1.1 to 1.4 including termination (S unrounded vs T; 2nd innings rounded down unless it would end before cessation), and latest start.

New self-tests: Appendix N Example 3 (15 overs a side; 4:25 / 4:35 / 5:35), the Almanac latest-start example (7:40pm → 9:45pm), and a BBL termination case (R 71, S 17.75, 2nd innings 17). Independent expectations added to `verification/bbl_expectations.py`.

Note: with a 10 or 15 minute interval and the scheduled cessation, the round-up branch of the termination rule can never fire for BBL, because rounding down loses under one over (4 min) and the interval is longer than that. It is harmless and left in.

Open, not changed:
- The Almanac's 12.7.1 text for reduced innings still reads "(overs − 1) × 4 + 3, 12.8.2.6 shall also apply", while the PCs say overs × 4 + 3. The app follows the PCs. Whether the 12.8.2.6 one-over allowance is added to the shown finish time is a question for CA.
- The Almanac's side note on fielders outside the circle for overs 19 and 20 says 4; PC 12.7.2 says 2 once the finish time has passed. The app shows neither.
- Appendix N (Chennai Opening Match, up to 80 min extra time only to complete a 5-over match) is not modelled.
- Team and venue lists are still marked BBL|14.
