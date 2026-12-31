# Checks in this repo must be able to fail

Written 31 December 2026, after three checks in one day reported success while
proving nothing. Every rule below comes from one of them.

## Rules

1. **No `|| true` on anything that carries a result.** A publish step, a push, a
   copy of the summary, an upload: if it fails, the job must fail. If the step is
   genuinely optional, say why in a comment and make the optional part narrow.
2. **A check that records FAIL must fail the job.** Writing "FAIL" into a summary
   file and exiting 0 is not a check. `suhoor_check.sh` records PASS/FAIL lines
   for the summary and then exits non-zero if any line starts with FAIL.
3. **Never verify a subset.** "The assets are there and the Dart libraries
   match" passed while the prayer widget and the suhoor alarm were missing from
   the branch. Compare the complete file list, both ways: everything in the APK
   against the branch, and every file the branch builds against the APK.
4. **Prove the check can fail.** Before trusting a new check, break the thing on
   purpose once and watch it go red. A check that has never failed is a check
   nobody has tested.
5. **A seed that does not land is a silent no-op.** Flutter stores
   `shared_preferences` keys in `FlutterSharedPreferences.xml` with a `flutter.`
   prefix, and doubles must be written as `<double>`. Assert the seed was read
   (log the value the app sees) instead of assuming the file took effect.
6. **Read the result, not the tick.** The summary is the verdict; the green job
   is not.

## What went wrong, so it does not happen again

- A CI job printed PASS/FAIL into a summary and exited 0. Two runs were green
  while the feature was broken.
- A "verification" compared assets and Dart libraries only, and reported main as
  equivalent to the shipped branch when main was 17 commits behind and missing
  the prayer widget and the suhoor alarm.
- A publish step ended in `git push ... || true`. The push was rejected as a
  non-fast-forward and the job still reported success, so a finished test result
  was never published.
