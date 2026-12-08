#include "db/DatabaseInitializer.h"

#include <stdexcept>
#include <string>
#include <utility>

namespace workout::infra {
namespace {

struct Migration {
    int version;
    const char* file;
};

constexpr Migration kMigrations[] = {
    {2, "migrations/002_add_selection_priority.sql"},
};

[[nodiscard]] int readUserVersion(Database& db) {
    Statement stmt(db.getRawConnection(), "PRAGMA user_version;");
    if (!stmt.step()) {
        throw std::runtime_error(
            "DatabaseInitializer: failed to read PRAGMA user_version");
    }
    return stmt.columnInt(0);
}

// Roll back without hiding the original exception.
void rollbackQuietly(Database& db) noexcept {
    try {
        db.rollback();
    } catch (...) {
    }
}

template <typename Fn>
void runInTransaction(Database& db, Fn&& operation) {
    db.beginTransaction();
    try {
        operation();
        db.commit();
    } catch (...) {
        rollbackQuietly(db);
        throw;
    }
}

} // namespace

DatabaseInitializer::DatabaseInitializer(Database& db, std::string dataDir)
    : db_(db), dataDir_(std::move(dataDir)) {}

void DatabaseInitializer::initialize() {
    const int version = readSchemaVersion();

    if (version > kCurrentSchemaVersion) {
        throw std::runtime_error(
            "Database schema version " + std::to_string(version) +
            " is newer than supported version " +
            std::to_string(kCurrentSchemaVersion));
    }

    if (version == 0) {
        // A fresh database is created completely or not at all: if the schema
        // or the seed fails, the file stays empty and initialization can be
        // retried.
        runInTransaction(db_, [this] {
            db_.executeFile(dataPath("schema.sql"));
            if (readUserVersion(db_) != kCurrentSchemaVersion) {
                throw std::runtime_error(
                    "DatabaseInitializer: schema.sql did not set schema version " +
                    std::to_string(kCurrentSchemaVersion));
            }
            db_.executeFile(dataPath("seed.sql"));
        });
    } else {
        for (int target = version + 1; target <= kCurrentSchemaVersion; ++target) {
            const Migration* migration = nullptr;
            for (const auto& candidate : kMigrations) {
                if (candidate.version == target) {
                    migration = &candidate;
                    break;
                }
            }
            if (migration == nullptr) {
                throw std::runtime_error(
                    "DatabaseInitializer: no migration for schema version " +
                    std::to_string(target));
            }

            // Each migration is atomic: a failing statement or a missing
            // version bump rolls the whole file back.
            runInTransaction(db_, [this, migration, target] {
                db_.executeFile(dataPath(migration->file));
                const int actual = readUserVersion(db_);
                if (actual != target) {
                    throw std::runtime_error(
                        "DatabaseInitializer: migration '" +
                        std::string(migration->file) +
                        "' did not set schema version " + std::to_string(target) +
                        " (got " + std::to_string(actual) + ")");
                }
            });
        }

        // The catalog is refreshed on every run; the seed itself is atomic,
        // so a broken seed cannot leave a partially updated catalog.
        runInTransaction(db_, [this] { db_.executeFile(dataPath("seed.sql")); });
    }

    const int actual = readSchemaVersion();
    if (actual != kCurrentSchemaVersion) {
        throw std::runtime_error(
            "DatabaseInitializer: expected schema version " +
            std::to_string(kCurrentSchemaVersion) + " after migration, got " +
            std::to_string(actual));
    }
}

int DatabaseInitializer::readSchemaVersion() {
    return readUserVersion(db_);
}

std::string DatabaseInitializer::dataPath(const std::string& relative) const {
    if (dataDir_.empty()) {
        return relative;
    }
    return dataDir_ + "/" + relative;
}

} // namespace workout::infra
