<?php

// phpunit.xml bootstrap. PHPUnit applies phpunit.xml's <ini> values in EVERY process that loads
// the configuration — including the Pest --parallel PARENT, which runs no tests and so never hits
// the per-test set_time_limit(300) reset (tests/Pest.php). On Windows the timer is wall-clock, so
// an unrearmed parent dies after 300s of orchestration (mid-suite, often inside Termwind). The
// parent has no PARATEST env; paratest only sets it on workers. Tests keep their per-test guard.

require __DIR__.'/../vendor/autoload.php';

if (getenv('PARATEST') === false) {
    set_time_limit(0);
}
