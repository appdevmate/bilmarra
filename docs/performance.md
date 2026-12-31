# Speed and cost, Phase 10 (31 Dec 2026)

Measured with `npm --prefix functions run measure` on the emulators: 2,000
people, 2,000 open trips, 5,000 requests. The script counts documents read
and written. **Fact:** these numbers are the same in the real cloud, and
they decide the cost. **Not measured:** times in the real cloud and the
frame rate on a phone. Times on the emulators say little.

The script copies the queries of the app; it does not run the app. Reads
made by security rules come on top: one more for the lists of offers,
messages, shared numbers, order events and support messages, and for exact
trips.

## Reads and writes

| What | Reads | Writes |
|---|---|---|
| Start: own profile, settings, badge | 24 | 0 |
| Places (once per start) | 40 | 0 |
| Home | 60 | 0 |
| Search, first page | 20 to 60 | 0 |
| Search sorted by fee, rating, newest or nearest | 100 | 0 |
| Trip page | 4 | 0 |
| One list on the Orders tab | up to 20 | 0 |
| Open a chat with 300 messages | 33 | 0 |
| Send a message | 11 | 6 |
| Publish a trip, with its triggers | 9 | 4 |
| Send a request | 15 | 6 |
| Accept an offer | 8 | 9 |
| Change the name, with 3 open trips | 18 | 5 |
| The jobs every 15 minutes together | about 65 | 0 when nothing is due |
| Daily jobs together | about 900 | 0 when nothing is due |
| Dashboard Overview | 2,084 | 1 |
| Dashboard, one list page | 77 | 1 |

## What was changed

1. **Category and start area together on the server** (BLM-T-0044). "Malls
   from Al Khor": before 60 reads and 16 of 82 trips, now 20 reads and a full
   page.
2. **"Tomorrow"** no longer reads trips that end today. A test with 70 trips
   today: one page read instead of four.
3. **Honest text.** When the first pages hold nothing that fits, the app said
   "No trips match" although later pages could have some. Now it says so.
4. **Reminders** look before they write. A reminder already sent cost a
   refused write every 15 minutes.
5. **Pictures** are decoded at the size they have on the screen.

## Looked at, not changed

- **Search service:** not needed at this size, and it costs money. Rare mixes
  of filters ("tomorrow evening, fee up to 15") still need "Load more".
  Look again above 2,000 open trips at one time.
- **Start of the functions:** loading all code takes 0.3 s, more than half of
  it is the Firebase library itself. Loading less code would win little.
- **Long lists** (Trips, Orders, chat): pages of 20 to 30, and only the rows
  on the screen are built. Checked by reading the code. A frame rate needs a
  phone.
- **Dashboard Overview** reads each open trip once. One admin opens it a few
  times a day.

## 1,000 active people a day (estimate)

**Assumption** per person and day: 3 starts, 3 times Home, 3 searches, 3 trip
pages, 3 times the Orders tab, 2 chats opened, 5 messages; one in ten
publishes a trip, one in five sends a request.

- About **600 reads and 40 writes** per person and day.
- About **600,000 reads and 40,000 writes** a day in all. The jobs add about
  7,000 reads.
- Home and the places list are half of it. The next saving, when it matters:
  keep the places on the phone for a day (BLM-T-0111).
- Prices are checked in Phase 11, with the real project.
