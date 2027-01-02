#pragma once
static_assert(__cplusplus > 202002L, "Pixmony requires C++23 mode");
#include <string>
#include "vendor/json.hpp"
namespace pixmony {
using Json = nlohmann::json;
std::string Encode(const std::string &value);
Json ParseCallback(const std::string &uri);
Json Plan(const std::string &operation, const Json &args);
Json DecodeFeed(const Json &response);
Json DecodeDetailData(const Json &input);
Json DecodeCloudMutes(const Json &response);
Json DecodeUgoira(const Json &response);
Json DownloadPages(const Json &input);
Json DecodeSession(const Json &response);
Json DecodeProfile(const Json &response);
Json DecodeWebProfile(const Json &response);
Json DecodeReportTopics(const Json &response);
Json DecodeTrending(const Json &response);
Json DecodeSuggestions(const Json &response);
Json DecodeSearch(const Json &response);
Json DecodeNovelText(const Json &response);
}
