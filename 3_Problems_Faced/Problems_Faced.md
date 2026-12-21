# Problems faced

Entries 1 to 3 come from earlier SSMS captures. Entries 4 to 6 came from source review. Entries 7 and 8 concern fixture history and test coverage. Entries 9 and 10 occurred during the new local run.

## 1. Validation stopped near RowCount [runtime]

**What went wrong.** SQL Server stopped the validation script at RowCount.  
**Cause.** A counter used a reserved SQL word.  
**Correction.** Use count expressions directly and name totals RowTotal.  
**Lesson.** Avoid keywords for aliases. See problem06.webp.

## 2. Readiness failed separately [runtime]

**What went wrong.** Script 09 still failed when run on its own.  
**Cause.** The same alias survived in a second file.  
**Correction.** Use RowTotal in script 09.  
**Lesson.** Search the whole script set. See problem09a.webp.

## 3. A missing check looked successful [runtime]

**What went wrong.** The summary showed success even though a check was missing.  
**Cause.** A short CheckID truncated a label. The summary ignored missing rows.  
**Correction.** Remove the fragile label table. Throw on a failed assertion and count completed checks.  
**Lesson.** Reconcile the test count with the inventory. See problem09b.webp.

## 4. Valid targets could be rejected [code review]

**What went wrong.** Six triggers could reject valid targets.  
**Cause.** An unconditional THROW sat outside the intended branch.  
**Correction.** Enclose the error in the IF block in six triggers.  
**Lesson.** Exercise valid inserts as well as rejection.

## 5. Q07 lost the status column [code review]

**What went wrong.** Q07 needed a status field that was missing from the intermediate results.  
**Cause.** An earlier common table expression omitted a field used later.  
**Correction.** Filter the action directly and join held packs.  
**Lesson.** Verify each projected column through to the final grid.

## 6. Historical recipes could change [code review]

**What went wrong.** Used recipes could gain ingredients, and an open version could not be closed safely.  
**Cause.** The trigger missed inserts and the period rule prevented closing an open version.  
**Correction.** Fixed and tested. Check both row sets, allow one safe end and test I30 to I33 and I36.  
**Lesson.** Test both a forbidden edit and a permitted rollover.

## 7. Consumption before receipt [code review]

**What went wrong.** Fourteen lots appeared to be used before receipt.  
**Cause.** Earlier fixture dates were generated separately and 14 receipts fell after first use.  
**Correction.** Set receipt dates in 05. V28 checks receipt, use and expiry.  
**Lesson.** Generate related dates together.

## 8. The cycle test reached 51021 [runtime]

**What went wrong.** The attempted loop returned timing error 51021 instead of cycle error 51023.  
**Cause.** Every strictly timed edge advances time. A return edge necessarily breaks chronology.  
**Correction.** Check reachability first. I15 closes B04 to B01 after B04 finishes and catches 51023. I13 tests a late acyclic edge for 51021.  
**Lesson.** No fully time-valid cycle exists. Assert the exact error.

## 9. Index creation failed in sqlcmd [runtime]

**What went wrong.** sqlcmd could not create the filtered indexes.  
**Cause.** The default session had QUOTED_IDENTIFIER off for filtered indexes.  
**Correction.** Enable it in setup and pass -I to sqlcmd.  
**Lesson.** Run using the actual delivery tool.

## 10. The catalog reported 26 keys [runtime]

**What went wrong.** The key count was 26 for 25 factory tables.  
**Cause.** The helper table type also declared a primary key.  
**Correction.** Deduplicate affected keys with UNION and remove the type key.  
**Lesson.** Count helper objects separately from factory tables.
