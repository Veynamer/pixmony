#pragma once
#include <string>
#include "vendor/json.hpp"
namespace pixmony {
using Json = nlohmann::json;
std::string Encode(const std::string &value);
Json ParseCallback(const std::string &uri);
Json Plan(const std::string &operation, const Json &args);
Json DecodeFeed(const Json &response);
Json DecodeSession(const Json &response);
Json DecodeProfile(const Json &response);
}
