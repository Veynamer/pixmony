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
    assert(search["url"].get<std::string>().find("cat%26sort%3Dpopular") != std::string::npos);
    assert(Plan("bookmarkAdd", {{"id", "42"}})["body"] == "illust_id=42&restrict=public");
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
    assert(page["items"][0]["bookmarked"] == true);
    assert(page["next"] == "");
    artwork["image_urls"]["medium"] = "https://evil/image";
    assert(DecodeFeed({{"illust", artwork}})["items"][0]["preview"] == "");
    Json session = {{"access_token", "a"}, {"refresh_token", "r"}, {"expires_in", 3600}, {"user", {{"id", "7"}, {"name", "User"}}}};
    assert(DecodeSession({{"response", session}})["userId"] == "7");
    session["expires_in"] = 0;
    Reject([&] { DecodeSession(session); });
    Reject([] { DecodeFeed({{"error", {{"message", "unavailable"}}}}); });
    std::cout << "Pixmony core tests passed\n";
}
