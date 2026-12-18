<?php

namespace Tests;

use Illuminate\Database\DatabaseTransactionsManager;

/**
 * The test transactions manager: same bookkeeping as the parent, but afterCommit callbacks run
 * INLINE instead of being deferred. A test's root transaction never commits, so deferred
 * callbacks would never fire — and the only producer is PrintBroadcaster, whose realtime
 * messages (PrintJobChanged/PrintJobAvailable/PrintersChanged) the Feature tests assert on.
 * Running them inline is observationally equivalent inside a test: everything the callback reads
 * is the test's own uncommitted-but-visible-to-itself data. Production uses the parent class.
 */
class InlineAfterCommitTransactionsManager extends DatabaseTransactionsManager
{
    public function addCallback($callback)
    {
        $callback();
    }
}
