#include "core.h"
#include <stdexcept>
#include <cctype>
namespace pixmony {
namespace {
const std::string origin = "https://app-api.pixiv.net/";
std::string Id(const Json &v) {
    std::string id = v.is_string() ? v.get<std::string>() : v.dump();
    if (id.empty() || id.size() > 20) throw std::invalid_argument("Invalid ID");
    for (unsigned char c : id) if (!std::isdigit(c)) throw std::invalid_argument("Invalid ID");
    return id;
}
std::string Image(const Json &v) {
    if (!v.is_string()) return "";
    auto s = v.get<std::string>();
    return s.rfind("https://i.pximg.net/", 0) == 0 ? s : "";
}
std::string Next(const Json &v) {
    if (v.is_null()) return "";
    const auto s = v.get<std::string>();
    if (s.empty()) return "";
    if (s.rfind(origin + "v1/", 0) != 0 && s.rfind(origin + "v2/", 0) != 0)
        throw std::invalid_argument("Invalid pagination destination");
    if (s.find_first_of("\r\n\\#") != std::string::npos)
        throw std::invalid_argument("Invalid pagination URL");
    return s;
}
}
std::string Encode(const std::string &value) {
    const char *hex = "0123456789ABCDEF";
    std::string out;
    for (unsigned char c : value) {
        if ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
            (c >= '0' && c <= '9') || c == '-' || c == '_' || c == '.' || c == '~') out += c;
        else { out += '%'; out += hex[c >> 4]; out += hex[c & 15]; }
    }
    return out;
}
Json ParseCallback(const std::string &uri) {
    const std::string prefix = "pixiv://account";
    if (uri.size() > 8192 || uri.rfind(prefix, 0) != 0 || uri.find_first_of("\r\n\\#") != std::string::npos)
        throw std::invalid_argument("Invalid callback");
    auto suffix = uri.substr(prefix.size());
    if (suffix.rfind("/login?", 0) == 0) suffix.erase(0, 6);
    else if (suffix.rfind("/?", 0) == 0) suffix.erase(0, 1);
    if (suffix.empty() || suffix.front() != '?') throw std::invalid_argument("Invalid callback");
    std::string code;
    bool found = false;
    auto decode = [](const std::string &raw) {
        std::string value;
        auto hex = [](char c) -> int {
            if (c >= '0' && c <= '9') return c - '0';
            if (c >= 'a' && c <= 'f') return c - 'a' + 10;
            if (c >= 'A' && c <= 'F') return c - 'A' + 10;
            return -1;
        };
        for (size_t i = 0; i < raw.size(); ++i) {
            unsigned char c = raw[i];
            if (c == '%') {
                if (i + 2 >= raw.size() || hex(raw[i+1]) < 0 || hex(raw[i+2]) < 0)
                    throw std::invalid_argument("Invalid encoding");
                c = (hex(raw[i+1]) << 4) | hex(raw[i+2]); i += 2;
            } else if (c == '+') c = ' ';
            if (c <= 32 || c >= 127) throw std::invalid_argument("Invalid code");
            value += static_cast<char>(c);
        }
        return value;
    };
    size_t pos = 1;
    while (pos < suffix.size()) {
        auto end = suffix.find('&', pos);
        if (end == std::string::npos) end = suffix.size();
        auto pair = suffix.substr(pos, end - pos);
        auto eq = pair.find('=');
        auto key = decode(pair.substr(0, eq));
        if (key == "error") throw std::invalid_argument("Authorization denied");
        if (key == "code") {
            if (found || eq == std::string::npos) throw std::invalid_argument("Duplicate code");
            code = decode(pair.substr(eq + 1)); found = true;
        }
        pos = end + 1;
    }
    if (!found || code.empty() || code.size() > 4096) throw std::invalid_argument("Missing code");
    return {{"code", code}};
}
Json Plan(const std::string &op, const Json &a) {
    std::string path, body, method = "GET";
    bool auth = true;
    if (op == "recommended") path = "v1/illust/recommended?filter=for_android";
    else if (op == "manga") path = "v1/manga/recommended?filter=for_android";
    else if (op == "ranking") path = "v1/illust/ranking?mode=day&filter=for_android";
    else if (op == "trending") path = "v1/trending-tags/illust?filter=for_android";
    else if (op == "following") path = "v2/illust/follow?restrict=public";
    else if (op == "bookmarks") path = "v1/user/bookmarks/illust?restrict=public&user_id=" + Id(a.at("userId"));
    else if (op == "search") {
        auto word = a.at("word").get<std::string>();
        if (word.empty() || word.size() > 1024) throw std::invalid_argument("Invalid search term");
        path = "v1/search/illust?search_target=partial_match_for_tags&sort=date_desc&filter=for_android&word=" + Encode(word);
    } else if (op == "detail") path = "v1/illust/detail?illust_id=" + Id(a.at("id"));
    else if (op == "related") path = "v2/illust/related?filter=for_android&illust_id=" + Id(a.at("id"));
    else if (op == "profile") path = "v2/user/detail?filter=for_android&user_id=" + Id(a.at("userId"));
    else if (op == "user") path = "v1/user/illusts?filter=for_android&type=illust&user_id=" + Id(a.at("userId"));
    else if (op == "bookmarkAdd" || op == "bookmarkDelete") {
        path = op == "bookmarkAdd" ? "v2/illust/bookmark/add" : "v1/illust/bookmark/delete";
        method = "POST"; body = "illust_id=" + Id(a.at("id"));
        if (op == "bookmarkAdd") body += "&restrict=public";
    } else if (op == "next") {
        auto url = Next(a.at("next"));
        if (url.empty()) throw std::invalid_argument("No next page");
        path = url.substr(origin.size());
    } else if (op == "authorize") {
        const auto code = a.at("code").get<std::string>();
        const auto verifier = a.at("verifier").get<std::string>();
        if (code.empty() || code.size() > 4096 || verifier.size() < 43 || verifier.size() > 128)
            throw std::invalid_argument("Invalid authorization parameters");
        for (unsigned char c : verifier)
            if (!std::isalnum(c) && c != '-' && c != '.' && c != '_' && c != '~')
                throw std::invalid_argument("Invalid verifier");
        auth = false; method = "POST"; path = "auth/token";
        body = "client_id=MOBrBDS8blbauoSck0ZfDbtuzpyT&client_secret=lsACyCD94FhDUtGTXi3QzcFE2uU1hqtDaKeqrdwj&grant_type=authorization_code&get_secure_url=1&include_policy=true&redirect_uri=" +
            Encode("https://app-api.pixiv.net/web/v1/users/auth/pixiv/callback") +
            "&code=" + Encode(code) + "&code_verifier=" + Encode(verifier);
    } else if (op == "refresh") {
        auto token = a.at("refreshToken").get<std::string>();
        if (token.empty() || token.size() > 4096) throw std::invalid_argument("Invalid token");
        method = "POST"; auth = false;
        body = "client_id=MOBrBDS8blbauoSck0ZfDbtuzpyT&client_secret=lsACyCD94FhDUtGTXi3QzcFE2uU1hqtDaKeqrdwj&grant_type=refresh_token&get_secure_url=1&include_policy=true&refresh_token=" + Encode(token);
        path = "auth/token";
    } else throw std::invalid_argument("Unknown operation");
    return {{"url", (auth ? origin : "https://oauth.secure.pixiv.net/") + path},
            {"method", method}, {"body", body}, {"authenticated", auth}};
}
Json DecodeFeed(const Json &r) {
    if (r.contains("error")) throw std::runtime_error("Pixiv API error");
    Json items = Json::array();
    Json list = r.contains("illust") ? Json::array({r.at("illust")}) : r.at("illusts");
    for (const auto &i : list) {
        Json pages = Json::array(), originals = Json::array();
        if (i.contains("meta_pages")) for (const auto &p : i.at("meta_pages")) {
            auto url = Image(p.at("image_urls").value("large", Json("")));
            auto original = Image(p.at("image_urls").value("original", Json("")));
            pages.push_back(url.empty() ? original : url);
            originals.push_back(original);
        }
        auto urls = i.value("image_urls", Json::object());
        auto preview = Image(urls.value("medium", Json("")));
        auto large = Image(urls.value("large", Json("")));
        if (pages.empty()) {
            auto original = Image(i.value("meta_single_page", Json::object()).value("original_image_url", Json("")));
            if (!large.empty() || !original.empty()) {
                pages.push_back(large.empty() ? original : large);
                originals.push_back(original);
            }
        }
        auto user = i.value("user", Json::object());
        Json tags = Json::array();
        for (const auto &tag : i.value("tags", Json::array())) {
            auto name = tag.value("name", "");
            if (!name.empty()) tags.push_back(name);
        }
        items.push_back({{"id", Id(i.at("id"))}, {"title", i.value("title", "")},
            {"author", user.value("name", "")}, {"userId", Id(user.at("id"))},
            {"preview", preview}, {"pages", pages}, {"originalPages", originals}, {"bookmarked", i.value("is_bookmarked", false)},
            {"type", i.value("type", "illust")}, {"pageCount", i.value("page_count", 1)},
            {"avatar", Image(user.value("profile_image_urls", Json::object()).value("medium", Json("")))},
            {"caption", i.value("caption", "")}, {"tags", tags}, {"views", i.value("total_view", 0)},
            {"bookmarks", i.value("total_bookmarks", 0)}, {"created", i.value("create_date", "")},
            {"width", i.value("width", 0)}, {"height", i.value("height", 0)}});
    }
    return {{"items", items}, {"next", Next(r.value("next_url", Json(nullptr)))}};
}
Json DecodeTrending(const Json &r) {
    if (r.contains("error")) throw std::runtime_error("Pixiv API error");
    Json tags = Json::array();
    for (const auto &tag : r.at("trend_tags")) {
        auto name = tag.value("tag", "");
        if (name.empty()) continue;
        const auto urls = tag.value("illust", Json::object()).value("image_urls", Json::object());
        auto preview = Image(urls.value("square_medium", Json("")));
        if (preview.empty()) preview = Image(urls.value("medium", Json("")));
        auto translation = tag.value("translated_name", Json(nullptr));
        tags.push_back({{"name", name}, {"translation", translation.is_string() ? translation.get<std::string>() : ""},
            {"preview", preview}});
    }
    return tags;
}
Json DecodeProfile(const Json &r) {
    if (r.contains("error")) throw std::runtime_error("Pixiv API error");
    const auto &user = r.at("user");
    auto profile = r.value("profile", Json::object());
    return {{"id", Id(user.at("id"))}, {"name", user.value("name", "")},
        {"avatar", Image(user.value("profile_image_urls", Json::object()).value("medium", Json("")))},
        {"comment", user.value("comment", "")},
        {"works", profile.value("total_illusts", 0) + profile.value("total_manga", 0)},
        {"following", profile.value("total_follow_users", 0)}};
}
Json DecodeSession(const Json &r) {
    const auto &v = r.contains("response") ? r.at("response") : r;
    auto access = v.at("access_token").get<std::string>();
    auto refresh = v.at("refresh_token").get<std::string>();
    auto expires = v.at("expires_in").get<int>();
    if (access.empty() || refresh.empty() || expires <= 0) throw std::runtime_error("Invalid session");
    return {{"accessToken", access}, {"refreshToken", refresh}, {"expiresIn", expires},
        {"userId", Id(v.at("user").at("id"))}, {"name", v.at("user").value("name", "")}};
}
}
