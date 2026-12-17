#pragma once

#include <memory>
#include <string>

#include "db/Database.h"

namespace workout::app {

/**
 * @brief Opens the database and applies schema migrations and seed data.
 *
 * Both paths are injected by the caller. This class creates the parent
 * directory, opens the database, and delegates schema/seed initialization to
 * infra::DatabaseInitializer. It never hardcodes ~/.workout.
 */
class DatabaseInitializer {
public:
    DatabaseInitializer(std::string dbPath, std::string dataDir);

    /**
     * @brief Create the parent directory, open the DB, and apply migrations
     *        and seed data.
     *
     * @throws std::runtime_error if files are missing or the schema version is
     *         unsupported.
     */
    void initialize();

    [[nodiscard]] infra::Database& database();

private:
    void ensureParentDirectory() const;

    std::string dbPath_;
    std::string dataDir_;
    std::unique_ptr<infra::Database> db_;
};

} // namespace workout::app
