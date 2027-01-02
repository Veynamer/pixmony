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
    Json user = {{"user", artwork["user"]}, {"profile", {{"total_illusts", 8}, {"total_manga", 2}, {"total_follow_users", 12}}}};
    auto profile = DecodeProfile(user);
    assert(profile["id"] == "7" && profile["name"] == "Author");
    assert(profile["works"] == 10 && profile["following"] == 12);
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
    std::cout << "Pixmony core tests passed\n";
}
