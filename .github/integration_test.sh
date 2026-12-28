#!/bin/bash
# Runs the integration tests, and starts them again when Flutter hangs before they begin.
#
# Flutter waits without a limit for a line in the log of the simulator. On a slow machine, the app can
# print it before Flutter listens. A test that fails is never repeated.
for _ in 1 2 3; do
  perl -e 'alarm shift; exec @ARGV' "${LIMIT:-480}" flutter test integration_test "$@"
  result=$?
  [ $result -eq 142 ] || exit $result
  echo "No result in time, starting again"
done
exit 1
