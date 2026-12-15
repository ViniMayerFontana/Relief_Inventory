<?php

namespace Tests;

use App\Console\Commands\InstanceMigrate;
use Illuminate\Database\DatabaseTransactionsManager;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Foundation\Testing\RefreshDatabaseState;

/**
 * RefreshDatabase, but the one-time migrate:fresh loads the SchemaSnapshot, and the control and accounts
 * schemas (InstanceSchemas) are set up too and rolled back after each test like the main one. These
 * overrides have to live in a trait: Pest applies traits to each test class, and a trait's methods win
 * over ones inherited from Tests\TestCase.
 */
trait RefreshDatabaseFromSnapshot
{
    use RefreshDatabase {
        beginDatabaseTransaction as vendorBeginDatabaseTransaction;
        migrateFreshUsing as baseMigrateFreshUsing;
        refreshDatabase as baseRefreshDatabase;
    }

    /** Connection objects whose transaction must be rolled back at teardown, captured at begin. */
    private array $transactedConnections = [];

    public function refreshDatabase()
    {
        InstanceSchemas::prepare();
        $this->baseRefreshDatabase();
    }

    protected function connectionsToTransact()
    {
        return [null, ...array_keys(InstanceMigrate::INSTANCE_SCHEMAS)];
    }

    /**
     * Same as the vendor RefreshDatabase::beginDatabaseTransaction, but the teardown rolls back the
     * Connection OBJECTS captured here instead of re-resolving them by name. Resolving by name breaks
     * when something purges a connection mid-test (SwitchDatabase's purge when a warehouse password file
     * changes, Migrator::usingConnection's purge): `DB::connection($name)` then returns a fresh object
     * whose transaction counter is zero, so the rollBack is a no-op and the ORIGINAL PDO leaks with its
     * transaction open — the leaked InnoDB transaction holds metadata locks and the next test's
     * migrate:fresh DROP/prepare waits on them forever.
     */
    public function beginDatabaseTransaction()
    {
        $database = $this->app->make('db');

        $connections = $this->connectionsToTransact();

        $this->app->instance('db.transactions', $transactionsManager = new DatabaseTransactionsManager($connections));

        foreach ($connections as $name) {
            $connection = $database->connection($name);

            $this->transactedConnections[] = $connection;   // hold the object, not the name

            $connection->setTransactionManager($transactionsManager);

            $dispatcher = $connection->getEventDispatcher();

            $connection->unsetEventDispatcher();
            $connection->beginTransaction();
            $connection->setEventDispatcher($dispatcher);
        }

        $this->beforeApplicationDestroyed(function () {
            $this->rollBackTransactedConnections();
        });
    }

    /** The teardown rollback, callable early: tests that wipe and rebuild the schema
        (RestoreTest) must close these transactions BEFORE migrate:fresh, or its
        DROP ALL TABLES waits forever on their metadata locks from another PDO. */
    public function rollBackTransactedConnections(): void
    {
        foreach ($this->transactedConnections as $connection) {
            $dispatcher = $connection->getEventDispatcher();
            $connection->unsetEventDispatcher();

            if ($connection->getPdo() && ! $connection->getPdo()->inTransaction()) {
                RefreshDatabaseState::$migrated = false;
            }

            $connection->rollBack();
            $connection->setEventDispatcher($dispatcher);
            $connection->disconnect();
        }
        $this->transactedConnections = [];
    }

    protected function migrateFreshUsing()
    {
        return $this->baseMigrateFreshUsing() + SchemaSnapshot::freshOptions();
    }

    protected function afterRefreshingDatabase()
    {
        SchemaSnapshot::saveIfMissing();
    }
}
