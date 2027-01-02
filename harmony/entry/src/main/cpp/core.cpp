#include "core.h"
#include <stdexcept>
#include <cctype>
#include <chrono>
#include <initializer_list>
#include <algorithm>
#include <vector>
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
    if (s.rfind(origin + "v1/", 0) != 0 && s.rfind(origin + "v2/", 0) != 0 && s.rfind(origin + "v3/", 0) != 0)
        throw std::invalid_argument("Invalid pagination destination");
    if (s.find_first_of("\r\n\\#") != std::string::npos)
        throw std::invalid_argument("Invalid pagination URL");
    return s;
}
std::string Term(const Json &a) {
    auto word = a.at("word").get<std::string>();
    if (word.empty() || word.size() > 1024) throw std::invalid_argument("Invalid search term");
    return word;
}
std::string Choice(const Json &a, const char *key, const char *fallback, std::initializer_list<const char *> values) {
    const auto value = a.value(key, std::string(fallback));
    for (const auto *allowed : values) if (value == allowed) return value;
    throw std::invalid_argument("Invalid search option");
}
std::string Date(const Json &a, const char *key) {
    const auto value = a.value(key, std::string());
    if (value.empty()) return value;
    if (value.size() != 10 || value[4] != '-' || value[7] != '-') throw std::invalid_argument("Invalid date");
    for (size_t i = 0; i < value.size(); ++i)
        if (i != 4 && i != 7 && !std::isdigit(static_cast<unsigned char>(value[i]))) throw std::invalid_argument("Invalid date");
    const auto date = std::chrono::year(std::stoi(value.substr(0, 4))) /
        std::chrono::month(std::stoi(value.substr(5, 2))) / std::chrono::day(std::stoi(value.substr(8, 2)));
    if (!date.ok()) throw std::invalid_argument("Invalid date");
    return value;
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
    else if (op == "cloudMutes") path = "v1/mute/list";
    else if (op == "muteUserAdd" || op == "muteUserDelete" || op == "muteTagAdd" || op == "muteTagDelete") {
        method = "POST"; path = "v1/mute/edit";
        const bool user = op == "muteUserAdd" || op == "muteUserDelete";
        const bool add = op == "muteUserAdd" || op == "muteTagAdd";
        body = std::string(add ? "add_" : "delete_") + (user ? "user_ids%5B%5D=" : "tags%5B%5D=") + (user ? Id(a.at("userId")) : Encode(Term(a)));
    }
    else if (op == "ugoira") path = "v1/ugoira/metadata?illust_id=" + Id(a.at("id"));
    else if (op == "history" || op == "novelHistory") path = "v1/user/browsing-history/" + std::string(op == "history" ? "illusts" : "novels");
    else if (op == "historyAdd" || op == "novelHistoryAdd") {
        method = "POST";
        const std::string kind = op == "historyAdd" ? "illust" : "novel";
        path = "v2/user/browsing-history/" + kind + "/add"; body = kind + "_ids%5B%5D=" + Id(a.at("id"));
    }
    else if (op == "following") path = "v2/illust/follow?restrict=public";
    else if (op == "bookmarks") path = "v1/user/bookmarks/illust?restrict=public&user_id=" + Id(a.at("userId"));
    else if (op == "autocomplete") {
        path = "v2/search/autocomplete?merge_plain_keyword_results=true&word=" + Encode(Term(a));
    } else if (op == "searchId") {
        const auto kind = Choice(a, "kind", "illust", {"illust", "novel", "user"});
        const auto id = Id(a.at("word"));
        path = kind == "user" ? "v2/user/detail?filter=for_android&user_id=" + id :
            kind == "novel" ? "v2/novel/detail?novel_id=" + id : "v1/illust/detail?illust_id=" + id;
    } else if (op == "search") {
        auto word = Term(a);
        const auto kind = Choice(a, "kind", "illust", {"illust", "novel", "user"});
        const auto tag = a.value("bookmarkTag", std::string());
        if (kind != "user" && !tag.empty()) {
            const auto number = tag.substr(0, tag.find(' '));
            if (tag != number + " users入り" || number.empty() || number.size() > 5) throw std::invalid_argument("Invalid bookmark tag");
            Id(number); word += " " + tag;
        }
        const bool preview = kind != "user" && a.value("sort", "date_desc") == "popular_desc" && !a.value("premium", false);
        path = std::string("v1/search/") + (preview ? "popular-preview/" : "") + kind + "?filter=for_android&word=" + Encode(word);
        if (kind != "user") {
            const auto sort = Choice(a, "sort", "date_desc", {"date_desc", "date_asc", "popular_desc", "popular_male_desc", "popular_female_desc"});
            auto target = Choice(a, "target", "partial_match_for_tags", {"partial_match_for_tags", "exact_match_for_tags", "title_and_caption", "keyword"});
            if (kind == "novel" && target == "title_and_caption") target = "keyword";
            path += "&search_target=" + target + "&sort=" + sort +
                "&include_translated_tag_results=true&merge_plain_keyword_results=true&search_ai_type=" + (a.value("hideAi", true) ? "1" : "0");
            const auto start = Date(a, "startDate"), end = Date(a, "endDate");
            if (!start.empty() && !end.empty() && start > end) throw std::invalid_argument("Invalid date range");
            if (!start.empty()) path += "&start_date=" + start;
            if (!end.empty()) path += "&end_date=" + end;
            for (const auto *key : {"bookmarkMin", "bookmarkMax"}) {
                if (!a.contains(key)) continue;
                const auto number = a.at(key).get<int>();
                if (number < 0) throw std::invalid_argument("Invalid bookmark range");
                path += std::string(key == std::string("bookmarkMin") ? "&bookmark_num_min=" : "&bookmark_num_max=") + std::to_string(number);
            }
            if (a.contains("bookmarkMin") && a.contains("bookmarkMax") && a.at("bookmarkMin").get<int>() > a.at("bookmarkMax").get<int>())
                throw std::invalid_argument("Invalid bookmark range");
        }
    } else if (op == "novelText") path = "webview/v2/novel?id=" + Id(a.at("id"));
    else if (op == "detail") path = "v1/illust/detail?filter=for_android&illust_id=" + Id(a.at("id"));
    else if (op == "bookmarkDetail") path = "v2/illust/bookmark/detail?illust_id=" + Id(a.at("id"));
    else if (op == "comments") path = "v3/illust/comments?illust_id=" + Id(a.at("id"));
    else if (op == "commentReplies") path = "v2/illust/comment/replies?comment_id=" + Id(a.at("commentId"));
    else if (op == "stamps") path = "v1/stamps";
    else if (op == "emojis") path = "v1/emoji";
    else if (op == "mangaContext") path = "v1/illust-series/illust?filter=for_android&illust_id=" + Id(a.at("id"));
    else if (op == "commentAdd") {
        path = "v1/illust/comment/add"; method = "POST";
        const auto text = a.value("comment", std::string());
        size_t characters = 0;
        for (unsigned char c : text) if ((c & 0xc0) != 0x80) ++characters;
        if ((text.empty() && !a.contains("stampId")) || characters > 140) throw std::invalid_argument("Invalid comment");
        body = "illust_id=" + Id(a.at("id")) + "&comment=" + Encode(text);
        if (a.contains("parentCommentId")) body += "&parent_comment_id=" + Id(a.at("parentCommentId"));
        if (a.contains("stampId")) {
            const auto stamp = a.at("stampId").get<int>();
            if (stamp <= 0) throw std::invalid_argument("Invalid stamp");
            body += "&stamp_id=" + std::to_string(stamp);
        }
    } else if (op == "commentDelete") {
        path = "v1/illust/comment/delete"; method = "POST"; body = "comment_id=" + Id(a.at("commentId"));
    }
    else if (op == "related") path = "v2/illust/related?filter=for_android&illust_id=" + Id(a.at("id"));
    else if (op == "profile") path = "v2/user/detail?filter=for_android&user_id=" + Id(a.at("userId"));
    else if (op == "user") path = "v1/user/illusts?filter=for_android&type=" +
        Choice(a, "kind", "illust", {"illust", "manga"}) + "&user_id=" + Id(a.at("userId"));
    else if (op == "userNovels") path = "v1/user/novels?filter=for_android&user_id=" + Id(a.at("userId"));
    else if (op == "novelBookmarks") path = "v1/user/bookmarks/novel?restrict=public&user_id=" + Id(a.at("userId"));
    else if (op == "userFollowing") path = "v1/user/following?filter=for_android&restrict=public&user_id=" + Id(a.at("userId"));
    else if (op == "relatedUsers") path = "v1/user/related?filter=for_android&seed_user_id=" + Id(a.at("userId"));
    else if (op == "userSeries") path = "v1/user/illust-series?user_id=" + Id(a.at("userId"));
    else if (op == "mangaSeries") path = "v1/illust/series?filter=for_android&illust_series_id=" + Id(a.at("id"));
    else if (op == "novelSeries") path = "v2/novel/series?filter=for_android&series_id=" + Id(a.at("id"));
    else if (op == "webProfile") {
        const auto language = Choice(a, "language", "en", {"en", "ja", "ko", "zh", "zh_tw"});
        return {{"url", "https://www.pixiv.net/ajax/user/" + Id(a.at("userId")) + "?full=1&lang=" + language},
            {"method", "GET"}, {"body", ""}, {"authenticated", false}};
    } else if (op == "follow" || op == "unfollow") {
        path = op == "follow" ? "v1/user/follow/add" : "v1/user/follow/delete";
        method = "POST"; body = "user_id=" + Id(a.at("userId"));
        if (op == "follow") body += "&restrict=" + Choice(a, "restrict", "public", {"public", "private"});
    } else if (op == "novelBookmarkAdd" || op == "novelBookmarkDelete") {
        path = op == "novelBookmarkAdd" ? "v2/novel/bookmark/add" : "v1/novel/bookmark/delete";
        method = "POST"; body = "novel_id=" + Id(a.at("id"));
        if (op == "novelBookmarkAdd") body += "&restrict=" + Choice(a, "restrict", "public", {"public", "private"});
    } else if (op == "reportTopics") path = "v1/user/report/topic-list";
    else if (op == "commentReportTopics") path = "v1/illust/comment/report/topic-list";
    else if (op == "reportUser" || op == "reportComment") {
        const auto topic = a.at("topicId").get<int>();
        const auto description = a.at("description").get<std::string>();
        if (topic < 0 || description.empty() || description.size() > 16000) throw std::invalid_argument("Invalid report");
        path = op == "reportUser" ? "v2/user/report" : "v1/illust/comment/report"; method = "POST";
        body = std::string(op == "reportUser" ? "user_id=" : "comment_id=") + Id(a.at(op == "reportUser" ? "userId" : "commentId")) + "&topic_id=" + std::to_string(topic) + "&description=" + Encode(description);
    }
    else if (op == "bookmarkAdd" || op == "bookmarkDelete") {
        path = op == "bookmarkAdd" ? "v2/illust/bookmark/add" : "v1/illust/bookmark/delete";
        method = "POST"; body = "illust_id=" + Id(a.at("id"));
        if (op == "bookmarkAdd") {
            body += "&restrict=" + Choice(a, "restrict", "public", {"public", "private"});
            const auto tags = a.value("tags", Json::array());
            if (!tags.is_array() || tags.size() > 10) throw std::invalid_argument("Invalid bookmark tags");
            for (const auto &tag : tags) {
                const auto value = tag.get<std::string>();
                if (value.empty() || value.size() > 1024) throw std::invalid_argument("Invalid bookmark tag");
                body += "&tags%5B%5D=" + Encode(value);
            }
        }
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
        if (!i.contains("id") || Id(i.at("id")) == "0" || i.value("visible", Json(true)) == false || i.value("is_muted", Json(false)) == true) continue;
        Json pages = Json::array(), originals = Json::array(), mediums = Json::array();
        if (i.contains("meta_pages")) for (const auto &p : i.at("meta_pages")) {
            auto url = Image(p.at("image_urls").value("large", Json("")));
            auto original = Image(p.at("image_urls").value("original", Json("")));
            pages.push_back(url.empty() ? original : url);
            originals.push_back(original);
            mediums.push_back(Image(p.at("image_urls").value("medium", Json(""))));
        }
        auto urls = i.value("image_urls", Json::object());
        auto preview = Image(urls.value("medium", Json("")));
        auto large = Image(urls.value("large", Json("")));
        if (pages.empty()) {
            auto original = Image(i.value("meta_single_page", Json::object()).value("original_image_url", Json("")));
            if (!large.empty() || !original.empty()) {
                pages.push_back(large.empty() ? original : large);
                originals.push_back(original); mediums.push_back(preview);
            }
        }
        auto user = i.value("user", Json::object());
        Json tags = Json::array(), translatedTags = Json::array();
        for (const auto &tag : i.value("tags", Json::array())) {
            auto name = tag.value("name", "");
            if (!name.empty()) {
                tags.push_back(name);
                translatedTags.push_back({{"name", name}, {"translation", tag.contains("translated_name") && tag["translated_name"].is_string() ? tag["translated_name"] : Json("")}});
            }
        }
        items.push_back({{"id", Id(i.at("id"))}, {"title", i.value("title", "")},
            {"author", user.value("name", "")}, {"userId", Id(user.at("id"))},
            {"preview", preview}, {"pages", pages}, {"originalPages", originals}, {"mediumPages", mediums}, {"bookmarked", i.value("is_bookmarked", false)},
            {"type", i.value("type", "illust")}, {"pageCount", i.value("page_count", 1)},
            {"avatar", Image(user.value("profile_image_urls", Json::object()).value("medium", Json("")))},
            {"caption", i.value("caption", "")}, {"tags", tags}, {"translatedTags", translatedTags},
            {"followed", user.value("is_followed", false)}, {"comments", i.value("total_comments", Json(nullptr))},
            {"series", i.value("series", Json(nullptr))}, {"views", i.value("total_view", 0)},
            {"bookmarks", i.value("total_bookmarks", 0)}, {"created", i.value("create_date", "")},
            {"xRestrict", i.value("x_restrict", 0)}, {"width", i.value("width", 0)}, {"height", i.value("height", 0)}});
    }
    for (auto &item : items) {
        auto &series = item["series"];
        if (series.is_object() && !series.value("id", Json(nullptr)).is_null()) {
            series = {{"id", Id(series.at("id"))}, {"title", series.value("title", "")}, {"caption", ""},
                {"preview", ""}, {"count", 0}, {"kind", "manga"}};
        } else series = nullptr;
    }
    return {{"items", items}, {"next", Next(r.value("next_url", Json(nullptr)))}};
}
namespace {
std::string CommentImage(const Json &value) {
    if (!value.is_string()) return "";
    const auto url = value.get<std::string>();
    return url.starts_with("https://i.pximg.net/") || url.starts_with("https://s.pximg.net/") ? url : "";
}
Json Comment(const Json &value, int depth = 0) {
    const auto user = value.value("user", Json::object());
    Json result = {{"id", Id(value.at("id"))}, {"text", value.value("comment", "")}, {"date", value.value("date", "")},
        {"userId", Id(user.at("id"))}, {"name", user.value("name", "")},
        {"avatar", Image(user.value("profile_image_urls", Json::object()).value("medium", Json("")))},
        {"hasReplies", value.value("has_replies", false)}, {"stamp", ""}};
    if (value.contains("stamp") && value["stamp"].is_object()) result["stamp"] = CommentImage(value["stamp"].value("stamp_url", Json("")));
    if (depth == 0 && value.contains("parent_comment") && value["parent_comment"].is_object()) result["parent"] = Comment(value["parent_comment"], 1);
    return result;
}
}
Json DecodeDetailData(const Json &input) {
    const auto &r = input.at("response");
    if (r.contains("error")) throw std::runtime_error("Pixiv API error");
    const auto kind = input.at("kind").get<std::string>();
    if (kind == "bookmarkDetail") {
        const auto &bookmark = r.at("bookmark_detail");
        Json tags = Json::array(), suggestions = Json::array();
        for (const auto &tag : bookmark.value("tags", Json::array())) {
            const auto name = tag.value("name", "");
            if (name.empty()) continue;
            suggestions.push_back(name);
            if (tag.value("is_registered", false)) tags.push_back(name);
        }
        return {{"bookmarked", bookmark.value("is_bookmarked", false)}, {"restrict", bookmark.value("restrict", "public")},
            {"tags", tags}, {"suggestions", suggestions}};
    }
    if (kind == "comments" || kind == "commentReplies") {
        Json items = Json::array();
        for (const auto &comment : r.at("comments")) items.push_back(Comment(comment));
        return {{"items", items}, {"next", Next(r.value("next_url", Json(nullptr)))}};
    }
    if (kind == "commentAdd") return Comment(r.at("comment"));
    if (kind == "stamps" || kind == "emojis") {
        Json items = Json::array();
        for (const auto &entry : r.at(kind == "stamps" ? "stamps" : "emoji_definitions")) {
            const auto url = CommentImage(entry.value(kind == "stamps" ? "stamp_url" : "image_url_medium", Json("")));
            if (url.empty()) continue;
            items.push_back({{"id", entry.at(kind == "stamps" ? "stamp_id" : "id")},
                {"url", url}, {"slug", entry.value("slug", "")}});
        }
        return items;
    }
    if (kind == "mangaContext") {
        const auto context = r.value("illust_series_context", Json::object());
        const auto detail = r.value("illust_series_detail", Json::object());
        Json result = {{"title", detail.value("title", "")}, {"order", context.value("content_order", 0)}};
        for (const auto *key : {"prev", "next"}) {
            if (!context.contains(key) || !context[key].is_object()) continue;
            auto page = DecodeFeed({{"illust", context[key]}});
            if (!page["items"].empty()) result[key] = page["items"][0];
        }
        return result;
    }
    throw std::invalid_argument("Invalid artwork data kind");
}
Json DecodeCloudMutes(const Json &response) {
    if (response.contains("error")) throw std::runtime_error("Pixiv API error");
    Json items = Json::array();
    for (const auto &entry : response.value("muted_users", Json::array())) {
        const auto &user = entry.at("user");
        items.push_back({{"id", Id(user.at("id"))}, {"name", user.value("name", "")}, {"kind", "users"}});
    }
    for (const auto &entry : response.value("muted_tags", Json::array())) {
        const auto name = entry.at("tag").at("name").get<std::string>();
        items.push_back({{"id", name}, {"name", name}, {"kind", "tags"}});
    }
    return {{"items", items}, {"limit", response.value("mute_limit_count", 0)}, {"count", response.value("muted_count", 0)}};
}
Json DecodeUgoira(const Json &response) {
    if (response.contains("error")) throw std::runtime_error("Pixiv API error");
    const auto &metadata = response.at("ugoira_metadata");
    const auto url = Image(metadata.at("zip_urls").at("medium"));
    if (url.empty() || !url.ends_with(".zip")) throw std::invalid_argument("Invalid animation archive");
    const auto &frames = metadata.at("frames");
    if (!frames.is_array() || frames.empty() || frames.size() > 10000) throw std::invalid_argument("Invalid animation frames");
    for (const auto &frame : frames) {
        const auto file = frame.at("file").get<std::string>(); const auto delay = frame.at("delay").get<int>();
        if (file.empty() || file.size() > 100 || file.find("..") != std::string::npos || delay <= 0 || delay > 600000)
            throw std::invalid_argument("Invalid animation frame");
        for (unsigned char c : file) if (!std::isalnum(c) && c != '.' && c != '_' && c != '-') throw std::invalid_argument("Invalid frame name");
    }
    return {{"url", url}, {"frames", frames}};
}
// 下载仅使用 API 的原图字段，空页保留页码；绝不回退到缩略图或 master1200。
Json DownloadPages(const Json &input) {
    const auto &art = input.at("artwork");
    const auto id = Id(art.at("id"));
    const auto user = Id(art.at("userId"));
    auto format = input.value("format", std::string("{illust_id}_p{index}"));
    if (format.empty() || format.size() > 1024) throw std::invalid_argument("Invalid file name format");
    auto sanitize = [](std::string name) {
        for (auto &c : name) if (static_cast<unsigned char>(c) < 32 || std::string("/\\:*?\"<>|").find(c) != std::string::npos) c = '_';
        while (!name.empty() && (name.back() == '.' || name.back() == ' ')) name.pop_back();
        if (name.empty() || name == "." || name == "..") name = "Pixmony";
        // 按 UTF-8 边界截断，为扩展名和冲突后缀保留空间。
        if (name.size() > 180) { size_t end = 180; while ((static_cast<unsigned char>(name[end]) & 0xc0) == 0x80) --end; name.resize(end); }
        return name;
    };
    auto replace = [](std::string &value, const std::string &token, const std::string &replacement) {
        size_t pos = 0;
        while ((pos = value.find(token, pos)) != std::string::npos) { value.replace(pos, token.size(), replacement); pos += replacement.size(); }
    };
    std::vector<int> indices = input.at("indices").get<std::vector<int>>();
    std::sort(indices.begin(), indices.end());
    indices.erase(std::unique(indices.begin(), indices.end()), indices.end());
    Json result = Json::array();
    std::vector<std::string> names;
    auto originals = art.at("originalPages");
    const bool animated = art.value("type", "illust") == "ugoira";
    const auto animation = input.value("animation", Json::object());
    const bool gif = animated && input.value("ugoiraFormat", "gif") == "gif";
    if (animated) originals = Json::array({animation.at("url")});
    for (int index : indices) {
        if (index < 0 || static_cast<size_t>(index) >= originals.size()) throw std::invalid_argument("Original page unavailable");
        auto url = Image(originals.at(index));
        if (url.empty() || url.find("/img-master/") != std::string::npos || url.find("/c/") != std::string::npos)
            throw std::invalid_argument("Original page unavailable");
        const auto path = url.substr(0, url.find('?'));
        const auto dot = path.find_last_of('.');
        auto extension = dot == std::string::npos ? std::string() : path.substr(dot + 1);
        for (auto &c : extension) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
        if (extension != "jpg" && extension != "jpeg" && extension != "png" && extension != "gif" && extension != "webp" && !(animated && extension == "zip"))
            throw std::invalid_argument("Unsupported original image");
        auto name = format;
        replace(name, "{illust_id}", id); replace(name, "{title}", art.value("title", ""));
        replace(name, "{user_id}", user); replace(name, "{user_name}", art.value("author", ""));
        replace(name, "{index}", std::to_string(index));
        name = sanitize(name);
        if (std::find(names.begin(), names.end(), name) != names.end()) name += "_p" + std::to_string(index);
        names.push_back(name);
        result.push_back({{"index", index}, {"url", url}, {"fileName", name + "." + (gif ? "gif" : extension)}, {"animation", gif ? animation : Json(nullptr)}, {"archive", animated && !gif}, {"userId", user}, {"expectedWidth", index == 0 ? art.value("width", 0) : 0}, {"expectedHeight", index == 0 ? art.value("height", 0) : 0}});
    }
    if (result.empty()) throw std::invalid_argument("No original pages");
    return result;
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
Json DecodeSuggestions(const Json &r) {
    if (r.contains("error")) throw std::runtime_error("Pixiv API error");
    Json tags = Json::array();
    for (const auto &tag : r.at("tags")) {
        const auto name = tag.value("name", "");
        if (name.empty()) continue;
        const auto translation = tag.value("translated_name", Json(nullptr));
        tags.push_back({{"name", name}, {"translation", translation.is_string() ? translation.get<std::string>() : ""}});
    }
    return tags;
}
Json DecodeSearch(const Json &r) {
    if (r.contains("error")) throw std::runtime_error("Pixiv API error");
    Json items = Json::array();
    if (r.contains("illusts") || r.contains("illust")) {
        const auto feed = DecodeFeed(r);
        for (const auto &artwork : feed.at("items")) items.push_back({{"id", artwork.at("id")}, {"artwork", artwork}});
    } else if (r.contains("illust_series_details")) {
        for (const auto &series : r.at("illust_series_details")) {
            const auto cover = series.value("cover_image_urls", Json::object());
            items.push_back({{"id", Id(series.at("id"))}, {"series", {
                {"id", Id(series.at("id"))}, {"title", series.value("title", "")}, {"caption", series.value("caption", "")},
                {"preview", Image(cover.value("medium", cover.value("large", Json(""))))},
                {"count", series.value("series_work_count", 0)}, {"kind", "manga"}}}});
        }
    } else if (r.contains("user_previews")) {
        for (const auto &preview : r.at("user_previews")) {
            const auto profile = DecodeProfile(preview);
            items.push_back({{"id", profile.at("id")}, {"user", profile}});
        }
    } else if (r.contains("user")) {
        const auto profile = DecodeProfile(r);
        items.push_back({{"id", profile.at("id")}, {"user", profile}});
    } else {
        const auto list = r.contains("novel") ? Json::array({r.at("novel")}) : r.at("novels");
        for (const auto &novel : list) {
            if (!novel.contains("id") || Id(novel.at("id")) == "0" || novel.value("visible", Json(true)) == false || novel.value("is_muted", Json(false)) == true) continue;
            Json tags = Json::array();
            for (const auto &tag : novel.value("tags", Json::array())) if (!tag.value("name", "").empty()) tags.push_back(tag.at("name"));
            const auto user = novel.at("user");
            items.push_back({{"id", Id(novel.at("id"))}, {"novel", {
                {"id", Id(novel.at("id"))}, {"title", novel.value("title", "")},
                {"author", user.value("name", "")}, {"userId", Id(user.at("id"))},
                {"preview", Image(novel.value("image_urls", Json::object()).value("medium", Json("")))},
                {"xRestrict", novel.value("x_restrict", 0)}, {"caption", novel.value("caption", "")}, {"tags", tags}, {"bookmarked", novel.value("is_bookmarked", false)},
                {"series", novel.contains("series") && novel.at("series").is_object() && novel.at("series").contains("id") && Id(novel.at("series").at("id")) != "0" ? Json({
                    {"id", Id(novel.at("series").at("id"))}, {"title", novel.at("series").value("title", "")},
                    {"kind", "novel"}, {"preview", ""}, {"caption", ""}, {"count", 0}}) : Json(nullptr)}}}});
        }
    }
    for (auto &item : items) if (item.contains("novel") && item["novel"]["series"].is_null()) item["novel"].erase("series");
    return {{"items", items}, {"next", Next(r.value("next_url", Json(nullptr)))}};
}
Json DecodeNovelText(const Json &r) {
    const auto html = r.at("html").get<std::string>();
    const auto marker = html.find("novel:");
    const auto start = marker == std::string::npos ? marker : html.find('{', marker + 6);
    if (start == std::string::npos) throw std::runtime_error("Novel data unavailable");
    size_t depth = 0;
    bool quoted = false, escaped = false;
    for (size_t i = start; i < html.size(); ++i) {
        const auto c = html[i];
        if (quoted) {
            if (escaped) escaped = false;
            else if (c == '\\') escaped = true;
            else if (c == '"') quoted = false;
        } else if (c == '"') quoted = true;
        else if (c == '{') ++depth;
        else if (c == '}' && --depth == 0) {
            const auto data = Json::parse(html.substr(start, i - start + 1));
            const auto text = data.at("text").get<std::string>();
            if (text.empty()) throw std::runtime_error("Novel text unavailable");
            return text;
        }
    }
    throw std::runtime_error("Novel data unavailable");
}
namespace {
std::string TextValue(const Json &object, const std::string &key) {
    if (!object.is_object() || !object.contains(key) || !object.at(key).is_string()) return "";
    return object.at(key).get<std::string>();
}
void Field(Json &fields, const std::string &key, const std::string &value, const std::string &action = "") {
    if (value.empty()) return;
    for (const auto &field : fields) if (field.at("key") == key || (action == "link" && field.at("value") == value)) return;
    fields.push_back({{"key", key}, {"value", value}, {"action", action}});
}
const std::initializer_list<const char *> workspaceKeys = {"pc", "monitor", "tool", "scanner", "tablet", "mouse", "printer", "desktop", "music", "desk", "chair", "comment"};
}
Json DecodeProfile(const Json &r) {
    if (r.contains("error")) throw std::runtime_error("Pixiv API error");
    const auto &user = r.at("user");
    const auto profile = r.value("profile", Json::object());
    const auto workspace = r.value("workspace", Json::object());
    Json fields = Json::array(), workspaceFields = Json::array();
    Field(fields, "account", TextValue(user, "account"), "copy");
    for (const auto *key : {"webpage", "twitter_url", "pawoo_url"}) Field(fields, key, TextValue(profile, key), "link");
    Field(fields, "twitter_account", TextValue(profile, "twitter_account"), "copy");
    auto birthday = TextValue(profile, "birth");
    if (birthday.empty()) birthday = TextValue(profile, "birth_day");
    Field(fields, "birthday", birthday);
    for (const auto *key : {"region", "job"}) Field(fields, key, TextValue(profile, key));
    for (const auto *key : workspaceKeys) Field(workspaceFields, key, TextValue(workspace, key));
    return {{"id", Id(user.at("id"))}, {"name", TextValue(user, "name")}, {"account", TextValue(user, "account")},
        {"avatar", Image(user.value("profile_image_urls", Json::object()).value("medium", Json("")))},
        {"comment", TextValue(user, "comment")}, {"background", Image(TextValue(profile, "background_image_url"))},
        {"followed", user.value("is_followed", false)}, {"illustrations", profile.value("total_illusts", 0)},
        {"mangaCount", profile.value("total_manga", 0)}, {"novelCount", profile.value("total_novels", 0)},
        {"works", profile.value("total_illusts", 0) + profile.value("total_manga", 0)},
        {"following", profile.value("total_follow_users", 0)}, {"premium", profile.value("is_premium", false)},
        {"fields", fields}, {"workspace", workspaceFields}, {"workspaceImage", Image(TextValue(workspace, "workspace_image_url"))}};
}
Json DecodeWebProfile(const Json &input) {
    auto profile = input.at("profile");
    const auto &response = input.at("response");
    if (response.value("error", false)) throw std::runtime_error("Web profile unavailable");
    const auto &web = response.at("body");
    if (!web.is_object() || Id(web.at("userId")) != Id(profile.at("id"))) throw std::runtime_error("Mismatched profile");
    if (TextValue(profile, "comment").empty()) {
        auto comment = TextValue(web, "comment");
        if (comment.empty()) comment = TextValue(web, "commentHtml");
        profile["comment"] = comment;
    }
    auto &fields = profile["fields"];
    Field(fields, "webpage", TextValue(web, "webpage"), "link");
    const auto social = web.value("social", Json::object());
    if (social.is_object()) for (auto it = social.begin(); it != social.end(); ++it) {
        const auto key = it.key() == "twitter" ? "twitter_url" : it.key() == "pawoo" ? "pawoo_url" : it.key();
        Field(fields, key, TextValue(it.value(), "url"), "link");
    }
    for (const auto *key : {"gender", "age", "birthDay", "region", "job"}) {
        const auto value = web.value(key, Json::object());
        Field(fields, std::string(key) == "birthDay" ? "birthday" : key, TextValue(value, "name"));
    }
    const auto workspace = web.value("workspace", Json::object());
    for (const auto *key : workspaceKeys) {
        std::string suffix(key); suffix[0] = static_cast<char>(std::toupper(static_cast<unsigned char>(suffix[0])));
        Field(profile["workspace"], key, TextValue(workspace, "userWorkspace" + suffix));
    }
    if (TextValue(profile, "workspaceImage").empty()) {
        auto url = TextValue(workspace, "wsBigUrl");
        if (url.empty()) url = TextValue(workspace, "wsUrl");
        profile["workspaceImage"] = Image(url);
    }
    return profile;
}
Json DecodeReportTopics(const Json &r) {
    if (r.contains("error")) throw std::runtime_error("Pixiv API error");
    Json topics = Json::array();
    for (const auto &topic : r.at("topic_list")) topics.push_back({{"id", topic.at("topic_id")}, {"title", topic.at("topic_title")}});
    return topics;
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
