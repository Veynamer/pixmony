#include "napi/native_api.h"
#include "core.h"
#include <vector>
#include <stdexcept>
namespace {
std::string Read(napi_env env, napi_value value) {
    size_t size = 0;
    if (napi_get_value_string_utf8(env, value, nullptr, 0, &size) != napi_ok || size > 8 * 1024 * 1024)
        throw std::invalid_argument("Expected bounded string");
    std::vector<char> buffer(size + 1);
    if (napi_get_value_string_utf8(env, value, buffer.data(), buffer.size(), &size) != napi_ok)
        throw std::invalid_argument("Invalid string");
    return std::string(buffer.data(), size);
}
napi_value Dispatch(napi_env env, napi_callback_info info) {
    try {
        size_t count = 2;
        napi_value args[2];
        napi_get_cb_info(env, info, &count, args, nullptr, nullptr);
        if (count != 2) throw std::invalid_argument("Expected operation and JSON");
        const auto op = Read(env, args[0]);
        const auto input = pixmony::Json::parse(Read(env, args[1]));
        auto result = op == "parseCallback" ? pixmony::ParseCallback(input.at("uri").get<std::string>()) :
            op == "decodeFeed" ? pixmony::DecodeFeed(input) :
            op == "decodeDetailData" ? pixmony::DecodeDetailData(input) :
            op == "decodeCloudMutes" ? pixmony::DecodeCloudMutes(input) :
            op == "decodeUgoira" ? pixmony::DecodeUgoira(input) :
            op == "downloadPages" ? pixmony::DownloadPages(input) :
            op == "decodeProfile" ? pixmony::DecodeProfile(input) :
            op == "decodeWebProfile" ? pixmony::DecodeWebProfile(input) :
            op == "decodeReportTopics" ? pixmony::DecodeReportTopics(input) :
            op == "decodeTrending" ? pixmony::DecodeTrending(input) :
            op == "decodeSuggestions" ? pixmony::DecodeSuggestions(input) :
            op == "decodeSearch" ? pixmony::DecodeSearch(input) :
            op == "decodeNovelText" ? pixmony::DecodeNovelText(input) :
            op == "decodeSession" ? pixmony::DecodeSession(input) : pixmony::Plan(op, input);
        auto output = result.dump();
        napi_value value;
        napi_create_string_utf8(env, output.c_str(), output.size(), &value);
        return value;
    } catch (const std::exception &) {
        // 不向脚本层暴露可能包含令牌的输入或解析异常。
        napi_throw_error(env, "CORE_ERROR", "Pixmony core rejected the request or response");
        return nullptr;
    }
}
napi_value Init(napi_env env, napi_value exports) {
    napi_property_descriptor methods[] = {{"dispatch", nullptr, Dispatch, nullptr, nullptr, nullptr, napi_default, nullptr}};
    napi_define_properties(env, exports, 1, methods);
    return exports;
}
napi_module module = {1, 0, nullptr, Init, "pixmony", nullptr, {0}};
}
extern "C" __attribute__((constructor)) void RegisterPixmony() { napi_module_register(&module); }
