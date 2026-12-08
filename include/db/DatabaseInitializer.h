#pragma once

#include "Database.h"

#include <string>

namespace workout::infra {

/**
 * @brief Applies schema migrations and loads the reference exercise catalog.
 *
 * The initializer reads PRAGMA user_version and then:
 *  - 0: runs schema.sql, which creates the current schema;
 *  - 1..current-1: applies the missing files from data/migrations;
 *  - current: nothing to migrate;
 *  - newer than current: throws, because the database was created by a newer
 *    build of the application.
 *
 * After the schema is ready, seed.sql is applied on every run. The seed is
 * idempotent (INSERT ... ON CONFLICT (id) DO NOTHING), so it is safe to run
 * repeatedly while data errors still fail loudly.
 */
class DatabaseInitializer {
public:
    static constexpr int kCurrentSchemaVersion = 2;

    explicit DatabaseInitializer(Database& db, std::string dataDir = "data");

    void initialize();

private:
    [[nodiscard]] int readSchemaVersion();
    [[nodiscard]] std::string dataPath(const std::string& relative) const;

    Database& db_;
    std::string dataDir_;
};

} // namespace workout::infra
