#include "app/DatabaseInitializer.h"

#include "db/DatabaseInitializer.h"

#include <filesystem>
#include <stdexcept>
#include <string>
#include <utility>

namespace workout::app {
namespace {

bool isInMemoryPath(const std::string& path) {
    return path == ":memory:" || path.rfind("file:", 0) == 0;
}

} // namespace

DatabaseInitializer::DatabaseInitializer(std::string dbPath, std::string dataDir)
    : dbPath_(std::move(dbPath)), dataDir_(std::move(dataDir)) {}

void DatabaseInitializer::initialize() {
    if (db_) {
        return;
    }

    ensureParentDirectory();
    auto database = std::make_unique<infra::Database>(dbPath_);
    infra::DatabaseInitializer(*database, dataDir_).initialize();
    db_ = std::move(database);
}

infra::Database& DatabaseInitializer::database() {
    if (!db_) {
        throw std::logic_error("DatabaseInitializer::database: initialize() was not called");
    }
    return *db_;
}

void DatabaseInitializer::ensureParentDirectory() const {
    if (isInMemoryPath(dbPath_)) {
        return;
    }

    const std::filesystem::path parent = std::filesystem::path(dbPath_).parent_path();
    if (!parent.empty()) {
        std::filesystem::create_directories(parent);
    }
}

} // namespace workout::app
