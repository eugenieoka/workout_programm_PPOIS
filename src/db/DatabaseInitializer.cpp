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
    {3, "migrations/003_add_exercise_measurement.sql"},
};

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
        db_.executeFile(dataPath("schema.sql"));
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
            db_.executeFile(dataPath(migration->file));
        }
    }

    db_.executeFile(dataPath("seed.sql"));

    const int actual = readSchemaVersion();
    if (actual != kCurrentSchemaVersion) {
        throw std::runtime_error(
            "DatabaseInitializer: expected schema version " +
            std::to_string(kCurrentSchemaVersion) + " after migration, got " +
            std::to_string(actual));
    }
}

int DatabaseInitializer::readSchemaVersion() {
    Statement stmt(db_.getRawConnection(), "PRAGMA user_version;");
    if (!stmt.step()) {
        throw std::runtime_error(
            "DatabaseInitializer: failed to read PRAGMA user_version");
    }
    return stmt.columnInt(0);
}

std::string DatabaseInitializer::dataPath(const std::string& relative) const {
    if (dataDir_.empty()) {
        return relative;
    }
    return dataDir_ + "/" + relative;
}

} // namespace workout::infra
