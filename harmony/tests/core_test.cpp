#include "core.h"
#include <cassert>
#include <iostream>
using namespace pixmony;
template<class F> void Reject(F operation) {
    bool rejected = false;
    try { operation(); } catch (const std::exception &) { rejected = true; }
    assert(rejected);
}
int main() {
    assert(Encode("a b&猫") == "a%20b%26%E7%8C%AB");
    auto search = Plan("search", {{"word", "cat&sort=popular"}});
    assert(Plan("manga", Json::object())["url"] == "https://app-api.pixiv.net/v1/manga/recommended?filter=for_android");
    assert(Plan("trending", Json::object())["url"] == "https://app-api.pixiv.net/v1/trending-tags/illust?filter=for_android");
    auto trending = DecodeTrending({{"trend_tags", Json::array({
        {{"tag", "猫"}, {"translated_name", "cat"}, {"illust", {{"image_urls", {{"square_medium", "https://i.pximg.net/square.jpg"}}}}}},
        {{"tag", "漫画"}, {"translated_name", nullptr}, {"illust", {{"image_urls", {{"square_medium", "https://evil/image.jpg"}}}}}},
        {{"tag", ""}}
    })}});
    assert(trending.size() == 2);
    assert(trending[0]["name"] == "猫" && trending[0]["translation"] == "cat");
    assert(trending[0]["preview"] == "https://i.pximg.net/square.jpg");
    assert(trending[1]["preview"] == "" && trending[1]["translation"] == "");
    assert(DecodeTrending({{"trend_tags", Json::array()}}).empty());
    Reject([] { DecodeTrending({{"error", {{"message", "unavailable"}}}}); });
    assert(search["url"].get<std::string>().find("cat%26sort%3Dpopular") != std::string::npos);
    const auto filtered = Plan("search", {{"word", "猫"}, {"kind", "novel"}, {"target", "title_and_caption"},
        {"sort", "date_asc"}, {"hideAi", false}, {"startDate", "2024-02-29"}, {"endDate", "2024-03-01"}, {"bookmarkTag", "100 users入り"}})["url"].get<std::string>();
    assert(filtered.find("v1/search/novel?") != std::string::npos);
    assert(filtered.find("search_target=keyword&sort=date_asc") != std::string::npos);
    assert(filtered.find("search_ai_type=0&start_date=2024-02-29&end_date=2024-03-01") != std::string::npos);
    assert(filtered.find(Encode("猫 100 users入り")) != std::string::npos);
    assert(Plan("search", {{"word", "cat"}, {"kind", "user"}})["url"] == "https://app-api.pixiv.net/v1/search/user?filter=for_android&word=cat");
    assert(Plan("search", {{"word", "cat"}, {"kind", "user"}, {"bookmarkTag", "100 users入り"}})["url"] == "https://app-api.pixiv.net/v1/search/user?filter=for_android&word=cat");
    assert(Plan("search", {{"word", "cat"}, {"sort", "popular_desc"}})["url"].get<std::string>().find("search/popular-preview/illust?") != std::string::npos);
    assert(Plan("search", {{"word", "cat"}, {"sort", "popular_desc"}, {"premium", true}})["url"].get<std::string>().find("search/illust?") != std::string::npos);
    assert(Plan("searchId", {{"word", "42"}, {"kind", "novel"}})["url"] == "https://app-api.pixiv.net/v2/novel/detail?novel_id=42");
    assert(Plan("searchId", {{"word", "7"}, {"kind", "user"}})["url"] == "https://app-api.pixiv.net/v2/user/detail?filter=for_android&user_id=7");
    Reject([] { Plan("search", {{"word", "cat"}, {"target", "x&injected=true"}}); });
    Reject([] { Plan("search", {{"word", "cat"}, {"startDate", "2025-02-29"}}); });
    Reject([] { Plan("search", {{"word", "cat"}, {"startDate", "2025-03-01"}, {"endDate", "2025-02-28"}}); });
    Reject([] { Plan("searchId", {{"word", "cat"}}); });
    assert(Plan("search", {{"word", "cat"}, {"bookmarkMin", 100}, {"bookmarkMax", 299}})["url"].get<std::string>().find("bookmark_num_min=100&bookmark_num_max=299") != std::string::npos);
    Reject([] { Plan("search", {{"word", "cat"}, {"bookmarkMin", 300}, {"bookmarkMax", 100}}); });
    assert(Plan("autocomplete", {{"word", "猫 & dog"}})["url"] == "https://app-api.pixiv.net/v2/search/autocomplete?merge_plain_keyword_results=true&word=" + Encode("猫 & dog"));
    const auto suggestions = DecodeSuggestions({{"tags", Json::array({{{"name", "猫"}, {"translated_name", nullptr}}, {{"name", "猫耳"}, {"translated_name", "cat ears"}}})}});
    assert(suggestions[0]["translation"] == "" && suggestions[1]["translation"] == "cat ears");
    assert(DecodeNovelText({{"html", R"(prefix novel: {"text":"猫 } \"quoted\"","extra":{"nested":true}}, isOwnWork: false)"}}) == "猫 } \"quoted\"");
    Reject([] { DecodeNovelText({{"html", "no novel data"}}); });
    assert(Plan("bookmarkAdd", {{"id", "42"}})["body"] == "illust_id=42&restrict=public");
    assert(Plan("related", {{"id", "42"}})["url"] == "https://app-api.pixiv.net/v2/illust/related?filter=for_android&illust_id=42");
    assert(Plan("profile", {{"userId", "7"}})["url"] == "https://app-api.pixiv.net/v2/user/detail?filter=for_android&user_id=7");
    assert(Plan("refresh", {{"refreshToken", "a+b"}})["body"].get<std::string>().find("refresh_token=a%2Bb") != std::string::npos);
    const std::string verifier(43, 'A');
    auto authorization = Plan("authorize", {{"code", "a+b/&"}, {"verifier", verifier}});
    assert(authorization["url"] == "https://oauth.secure.pixiv.net/auth/token");
    assert(authorization["authenticated"] == false);
    assert(authorization["method"] == "POST");
    auto body = authorization["body"].get<std::string>();
    assert(body.find("grant_type=authorization_code") != std::string::npos);
    assert(body.find("code=a%2Bb%2F%26") != std::string::npos);
    assert(body.find("code_verifier=" + verifier) != std::string::npos);
    assert(body.find("redirect_uri=" + Encode("https://app-api.pixiv.net/web/v1/users/auth/pixiv/callback")) != std::string::npos);
    Reject([] { Plan("authorize", {{"code", "code"}, {"verifier", "short"}}); });
    Reject([] { Plan("authorize", {{"code", ""}, {"verifier", std::string(43, 'A')}}); });
    Reject([] { Plan("authorize", {{"code", "code"}, {"verifier", std::string(43, '&')}}); });
    assert(ParseCallback("pixiv://account/login?code=a%2Bb%2F%26")["code"] == "a+b/\u0026");
    assert(ParseCallback("pixiv://account/?code=abc&via=login")["code"] == "abc");
    for (const auto &uri : {"pixiv://account.evil?code=a", "pixiv://account@evil?code=a",
         "https://account?code=a", "pixiv://account?code=a&code=b", "pixiv://account?code=",
         "pixiv://account?code=%0a", "pixiv://account?code=%ZZ", "pixiv://account?error=denied&code=a",
         "pixiv://account?code=a#fragment", "pixiv://account?other=a"}) {
        Reject([&] { ParseCallback(uri); });
    }
    Reject([] { Plan("detail", {{"id", "42&x=1"}}); });
    Reject([] { Plan("next", {{"next", "https://app-api.pixiv.net.evil/v1/illust"}}); });
    Reject([] { Plan("next", {{"next", "https://app-api.pixiv.net@evil/v1/illust"}}); });
    Reject([] { Plan("next", {{"next", "http://app-api.pixiv.net/v1/illust"}}); });
    auto next = "https://app-api.pixiv.net/v1/illust/ranking?offset=30";
    assert(Plan("next", {{"next", next}})["url"] == next);
    Json artwork = {{"id", 42}, {"title", "Title"}, {"user", {{"id", 7}, {"name", "Author"}}},
        {"image_urls", {{"medium", "https://i.pximg.net/thumb.jpg"}, {"large", "https://i.pximg.net/large.jpg"}}},
        {"meta_pages", Json::array()}, {"is_bookmarked", true}};
    const auto searchPage = DecodeSearch({{"illusts", Json::array({artwork})}, {"next_url", "https://app-api.pixiv.net/v1/search/illust?offset=30"}});
    assert(searchPage["items"][0]["artwork"]["id"] == "42" && !searchPage["next"].get<std::string>().empty());
    const auto users = DecodeSearch({{"user_previews", Json::array({{{"user", artwork["user"]}}})}});
    assert(users["items"][0]["user"]["id"] == "7" && users["next"] == "");
    Json novel = {{"id", 99}, {"title", "Story"}, {"user", artwork["user"]}, {"tags", Json::array({{{"name", "猫"}}})},
        {"image_urls", {{"medium", "https://evil/cover.jpg"}}}};
    const auto novels = DecodeSearch({{"novel", novel}});
    assert(novels["items"][0]["novel"]["preview"] == "" && novels["items"][0]["novel"]["tags"][0] == "猫");
    Reject([] { DecodeSearch({{"error", {{"message", "unavailable"}}}}); });
    auto page = DecodeFeed({{"illusts", Json::array({artwork})}, {"next_url", nullptr}});
    assert(page["items"][0]["id"] == "42");
    assert(page["items"][0]["pages"][0] == "https://i.pximg.net/large.jpg");
    assert(page["items"][0]["originalPages"][0] == "");
    assert(page["items"][0]["bookmarked"] == true);
    assert(page["next"] == "");
    artwork["caption"] = "<p>Caption<br>line</p>";
    artwork["tags"] = Json::array({{{"name", "猫"}, {"translated_name", "cat"}}});
    artwork["total_view"] = 123;
    artwork["total_bookmarks"] = 45;
    artwork["user"]["profile_image_urls"] = {{"medium", "https://i.pximg.net/avatar.jpg"}};
    auto detail = DecodeFeed({{"illust", artwork}})["items"][0];
    assert(detail["tags"][0] == "猫");
    assert(detail["caption"] == "<p>Caption<br>line</p>");
    assert(detail["views"] == 123 && detail["bookmarks"] == 45);
    assert(detail["avatar"] == "https://i.pximg.net/avatar.jpg");
    artwork["meta_single_page"] = {{"original_image_url", "https://i.pximg.net/original.png"}};
    assert(DecodeFeed({{"illust", artwork}})["items"][0]["originalPages"][0] == "https://i.pximg.net/original.png");
    artwork["meta_pages"] = Json::array({
        {{"image_urls", {{"large", "https://i.pximg.net/p0.jpg"}, {"original", "https://i.pximg.net/p0.png"}}}},
        {{"image_urls", {{"large", "https://evil/p1.jpg"}, {"original", "https://evil/p1.png"}}}},
        {{"image_urls", {{"large", "https://i.pximg.net/p2.jpg"}, {"original", "https://i.pximg.net/p2.png"}}}}
    });
    auto manga = DecodeFeed({{"illust", artwork}})["items"][0];
    assert(manga["pages"].size() == 3 && manga["originalPages"].size() == 3);
    assert(manga["pages"][1] == "" && manga["originalPages"][1] == "");
    assert(manga["originalPages"][2] == "https://i.pximg.net/p2.png");
    // 下载计划只取原图，页码排序去重，不改变 URL 或扩展名。
    manga["title"] = "A/B:猫"; manga["width"] = 4000; manga["height"] = 6000;
    auto downloads = DownloadPages({{"artwork", manga}, {"indices", {2, 0, 2}}, {"format", "{illust_id}_{title}_p{index}"}});
    assert(downloads.size() == 2 && downloads[0]["index"] == 0 && downloads[1]["index"] == 2);
    assert(downloads[0]["url"] == "https://i.pximg.net/p0.png");
    assert(downloads[0]["fileName"] == "42_A_B_猫_p0.png");
    assert(downloads[0]["expectedWidth"] == 4000 && downloads[1]["expectedWidth"] == 0);
    assert(DownloadPages({{"artwork", manga}, {"indices", {0, 2}}, {"format", "title"}})[1]["fileName"] == "title_p2.png");
    Reject([&] { DownloadPages({{"artwork", manga}, {"indices", {1}}}); });
    Reject([&] { DownloadPages({{"artwork", manga}, {"indices", {3}}}); });
    manga["originalPages"][0] = "https://i.pximg.net/img-master/p0_master1200.jpg";
    Reject([&] { DownloadPages({{"artwork", manga}, {"indices", {0}}}); });
    assert(Plan("bookmarkAdd", {{"id", "42"}, {"restrict", "private"}})["body"] == "illust_id=42&restrict=private");
    assert(Plan("historyAdd", {{"id", "42"}})["body"] == "illust_ids%5B%5D=42");
    const auto animation = DecodeUgoira({{"ugoira_metadata", {{"zip_urls", {{"medium", "https://i.pximg.net/img-zip-ugoira/42.zip"}}},
        {"frames", Json::array({{{"file", "000000.jpg"}, {"delay", 80}}, {{"file", "000001.jpg"}, {"delay", 120}}})}}}});
    auto animatedArt = manga; animatedArt["type"] = "ugoira";
    const auto gif = DownloadPages({{"artwork", animatedArt}, {"indices", {0}}, {"animation", animation}})[0];
    assert(gif["fileName"] == "42_p0.gif" && gif["url"] == animation["url"] && gif["animation"]["frames"].size() == 2);
    const auto archive = DownloadPages({{"artwork", animatedArt}, {"indices", {0}}, {"animation", animation}, {"ugoiraFormat", "zip"}})[0];
    assert(archive["fileName"] == "42_p0.zip" && archive["archive"] == true);
    Reject([] { DecodeUgoira({{"ugoira_metadata", {{"zip_urls", {{"medium", "https://i.pximg.net/img-zip-ugoira/42.zip"}}},
        {"frames", Json::array({{{"file", "../outside.jpg"}, {"delay", 80}}})}}}}); });
    auto hiddenArtwork = artwork; hiddenArtwork["visible"] = false;
    auto mutedNovel = novel; mutedNovel["is_muted"] = true;
    assert(DecodeFeed({{"illusts", Json::array({hiddenArtwork})}})["items"].empty());
    assert(DecodeSearch({{"novels", Json::array({mutedNovel})}})["items"].empty());
    Json user = {{"user", artwork["user"]}, {"profile", {{"total_illusts", 8}, {"total_manga", 2}, {"total_follow_users", 12}}}};
    auto profile = DecodeProfile(user);
    assert(profile["id"] == "7" && profile["name"] == "Author");
    assert(profile["works"] == 10 && profile["following"] == 12);
    // 网页公开资料只能补齐同一作者，不能覆盖 App 字段或关注状态。
    user["user"]["is_followed"] = true;
    user["profile"]["webpage"] = "https://artist.example/";
    user["workspace"] = {{"tool", "App tool"}};
    auto appProfile = DecodeProfile(user);
    auto merged = DecodeWebProfile({{"profile", appProfile}, {"response", {{"body", {
        {"userId", "7"}, {"comment", "Public bio"}, {"webpage", "https://web.example/"},
        {"social", Json::array()}, {"age", {{"name", "30"}}}, {"gender", nullptr},
        {"workspace", {{"userWorkspaceTool", "Web tool"}, {"userWorkspacePc", "PC"}}}
    }}}}});
    assert(merged["comment"] == "Public bio" && merged["followed"] == true);
    assert(merged["fields"][0]["value"] == "https://artist.example/");
    assert(merged["workspace"][0]["value"] == "App tool" && merged["workspace"][1]["value"] == "PC");
    Reject([&] { DecodeWebProfile({{"profile", appProfile}, {"response", {{"body", {{"userId", "8"}}}}}}); });
    assert(Plan("user", {{"userId", "7"}, {"kind", "manga"}})["url"].get<std::string>().find("type=manga&user_id=7") != std::string::npos);
    assert(Plan("follow", {{"userId", "7"}, {"restrict", "private"}})["body"] == "user_id=7&restrict=private");
    assert(Plan("unfollow", {{"userId", "7"}})["method"] == "POST");
    Reject([] { Plan("follow", {{"userId", "7"}, {"restrict", "private&x=1"}}); });
    assert(Plan("webProfile", {{"userId", "7"}, {"language", "zh_tw"}})["authenticated"] == false);
    assert(Plan("reportUser", {{"userId", "7"}, {"topicId", 1}, {"description", "a&b"}})["body"] == "user_id=7&topic_id=1&description=a%26b");
    const auto series = DecodeSearch({{"illust_series_details", Json::array({{{"id", 3}, {"title", "Series"}, {"series_work_count", 4}}})}});
    assert(series["items"][0]["series"]["id"] == "3" && series["items"][0]["series"]["count"] == 4);
    user["user"]["profile_image_urls"]["medium"] = "https://evil/avatar.jpg";
    assert(DecodeProfile(user)["avatar"] == "");
    Reject([] { DecodeProfile({{"error", {{"message", "unavailable"}}}}); });
    artwork["image_urls"]["medium"] = "https://evil/image";
    assert(DecodeFeed({{"illust", artwork}})["items"][0]["preview"] == "");
    Json session = {{"access_token", "a"}, {"refresh_token", "r"}, {"expires_in", 3600}, {"user", {{"id", "7"}, {"name", "User"}}}};
    assert(DecodeSession({{"response", session}})["userId"] == "7");
    session["expires_in"] = 0;
    Reject([&] { DecodeSession(session); });
    Reject([] { DecodeFeed({{"error", {{"message", "unavailable"}}}}); });
    // 详情接口保持上游参数、分页版本及表单编码，评论图片仅接受 Pixiv CDN。
    assert(Plan("detail", {{"id", "42"}})["url"] == "https://app-api.pixiv.net/v1/illust/detail?filter=for_android&illust_id=42");
    assert(Plan("mangaContext", {{"id", "42"}})["url"] == "https://app-api.pixiv.net/v1/illust-series/illust?filter=for_android&illust_id=42");
    assert(Plan("bookmarkAdd", {{"id", "42"}, {"restrict", "private"}, {"tags", Json::array({"猫 & dog"})}})["body"] ==
        "illust_id=42&restrict=private&tags%5B%5D=" + Encode("猫 & dog"));
    Reject([] { Plan("bookmarkAdd", {{"id", "42"}, {"tags", std::vector<std::string>(11, "tag")}}); });
    assert(Plan("commentAdd", {{"id", "42"}, {"comment", "猫&test"}, {"parentCommentId", "3"}})["body"] ==
        "illust_id=42&comment=" + Encode("猫&test") + "&parent_comment_id=3");
    assert(Plan("commentAdd", {{"id", "42"}, {"stampId", 1}})["body"] == "illust_id=42&comment=&stamp_id=1");
    Reject([] { Plan("commentAdd", {{"id", "42"}, {"comment", std::string(141, 'a')}}); });
    Reject([] { Plan("commentAdd", {{"id", "42"}, {"comment", ""}}); });
    assert(Plan("reportComment", {{"commentId", "3"}, {"topicId", 1}, {"description", "a&b"}})["body"] == "comment_id=3&topic_id=1&description=a%26b");
    const auto bookmarkData = DecodeDetailData({{"kind", "bookmarkDetail"}, {"response", {{"bookmark_detail", {
        {"is_bookmarked", true}, {"restrict", "private"}, {"tags", Json::array({{{"name", "猫"}, {"is_registered", true}}, {{"name", "art"}, {"is_registered", false}}})}
    }}}}});
    assert(bookmarkData["tags"] == Json::array({"猫"}) && bookmarkData["suggestions"].size() == 2 && bookmarkData["restrict"] == "private");
    const std::string commentNext = "https://app-api.pixiv.net/v3/illust/comments?illust_id=42&offset=30";
    Json comment = {{"id", 3}, {"comment", "hello"}, {"user", {{"id", 7}, {"name", "author"}}}, {"has_replies", true},
        {"stamp", {{"stamp_url", "https://s.pximg.net/stamp.png"}}}};
    auto commentData = DecodeDetailData({{"kind", "comments"}, {"response", {{"comments", Json::array({comment})}, {"next_url", commentNext}}}});
    assert(commentData["next"] == commentNext && commentData["items"][0]["hasReplies"] == true);
    assert(commentData["items"][0]["stamp"] == "https://s.pximg.net/stamp.png");
    assert(Plan("next", {{"next", commentNext}})["url"] == commentNext);
    Reject([] { Plan("next", {{"next", "https://app-api.pixiv.net.evil/v3/comments"}}); });
    comment["stamp"]["stamp_url"] = "https://evil/stamp.png";
    assert(DecodeDetailData({{"kind", "commentAdd"}, {"response", {{"comment", comment}}}})["stamp"] == "");
    Reject([] { DecodeDetailData({{"kind", "comments"}, {"response", {{"error", {{"message", "failed"}}}}}}); });
    const auto emojiData = DecodeDetailData({{"kind", "emojis"}, {"response", {{"emoji_definitions", Json::array({
        {{"id", 1}, {"slug", "smile"}, {"image_url_medium", "https://s.pximg.net/emoji.png"}}
    })}}}});
    assert(emojiData[0]["slug"] == "smile" && emojiData[0]["id"] == 1);
    artwork["tags"] = Json::array({{{"name", "猫"}, {"translated_name", nullptr}}});
    artwork["series"] = {{"id", 8}, {"title", "Series"}}; artwork["user"]["is_followed"] = true; artwork["total_comments"] = 5;
    const auto detailData = DecodeFeed({{"illust", artwork}})["items"][0];
    assert(detailData["translatedTags"][0]["translation"] == "" && detailData["series"]["id"] == "8");
    assert(detailData["followed"] == true && detailData["comments"] == 5);
    std::cout << "Pixmony core tests passed\n";
}
