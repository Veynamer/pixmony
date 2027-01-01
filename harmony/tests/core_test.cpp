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
