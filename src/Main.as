const vec2   COORDS          = vec2(620.0f, 183.0f);
const vec2   DELTA_COORDS    = vec2(640.0f, 339.0f);
const string DATA_ATTR_NAME  = "MedalsInMenuData";
const int    FONT_SIZE       = 35;
const int    FONT_SIZE_DELTA = 30;
const float  MEDAL_PADDING   = 5.0f;
const int    NB_INFOS        = 6;
const float  SKEW_ANGLE      = -0.21f;
const float  STANDARD_RATIO  = 16.0f / 9.0f;

vec2                  g_coords;
vec2                  g_coordsDeltaRace;
vec2                  g_coordsDeltaStuntPlatform;
int                   g_fontSize;
int                   g_fontSizeDelta;
MapType               g_mapType             = MapType::Race;
float                 g_medalPadding;
float                 g_medalSize;
nvg::Font             g_nvgFont;
nvg::Texture@[]       g_nvgMedals;
bool                  g_refreshCampaign     = true;
bool                  g_refreshLiveCampaign = true;
bool                  g_refreshLiveTotd     = true;
bool                  g_refreshRoom         = true;
bool                  g_refreshTotd         = true;
vec2                  g_screenSize;
float                 g_spacing;
float                 g_textHeight;
float                 g_textWidth;

void Main() {
    g_screenSize = Display::GetSize();

    SetValues();

    g_nvgFont = nvg::LoadFont("Montserrat-Bold.ttf");

    g_nvgMedals.InsertLast(nvg::LoadTexture("assets/medal_author.png", nvg::TextureFlags::GenerateMipmaps));
    g_nvgMedals.InsertLast(nvg::LoadTexture("assets/medal_gold.png",   nvg::TextureFlags::GenerateMipmaps));
    g_nvgMedals.InsertLast(nvg::LoadTexture("assets/medal_silver.png", nvg::TextureFlags::GenerateMipmaps));
    g_nvgMedals.InsertLast(nvg::LoadTexture("assets/medal_bronze.png", nvg::TextureFlags::GenerateMipmaps));

    PatchLayersAsync();
}

void Render() {
    auto App = cast<CTrackMania>(GetApp());

    if (false
        or !enabled
        or App.CurrentPlayground !is null
        or App.Editor !is null
        or App.RootMap !is null
        or App.MenuManager is null
        or App.MenuManager.MenuCustom_CurrentManiaApp is null
        or App.MenuManager.MenuCustom_CurrentManiaApp.UILayers.Length == 0
        or (true
            and App.LoadProgress !is null
            and App.LoadProgress.State != NGameLoadProgress::EState::Disabled
        )
    ) {
        return;
    }

    int start, end;
    string pageName;
    CGameUILayer@ Layer;

    CGameUILayer@ CampaignDisplay;

    for (uint i = 0; i < App.MenuManager.MenuCustom_CurrentManiaApp.UILayers.Length; i++) {
        @Layer = App.MenuManager.MenuCustom_CurrentManiaApp.UILayers[i];
        if (false
            or Layer is null
            or Layer.LocalPage is null
            or !Layer.IsVisible
            or Layer.Type != CGameUILayer::EUILayerType::Normal
            or Layer.ManialinkPageUtf8.Length == 0
        ) {
            continue;
        }

        start = Layer.ManialinkPageUtf8.IndexOf("<");
        end = Layer.ManialinkPageUtf8.IndexOf(">");
        if (false
            or start == -1
            or end == -1
            or end <= start + 1
        ) {
            continue;
        }

        pageName = Layer.ManialinkPageUtf8.SubStr(start + 1, end - start - 1);

        if (pageName.Contains("Overlay_ReportSystem")) {
            auto report = cast<CGameManialinkFrame>(Layer.LocalPage.GetFirstChild("frame-report-system"));
            if (true
                and report !is null
                and report.Visible
            ) {
                return;
            }

        } else if (pageName.Contains("Page_CampaignDisplay")) {
            if (g_refreshCampaign) {
                g_refreshCampaign = false;
                warn("refreshing campaign page");
                RefreshLayer(Layer);
            }

            @CampaignDisplay = Layer;
            break;

        } else if (pageName.Contains("Page_RoomCampaignDisplay")) {
            if (g_refreshLiveCampaign) {
                g_refreshLiveCampaign = false;
                warn("refreshing live campaign page");
                RefreshLayer(Layer);
            }

            @CampaignDisplay = Layer;
            break;

        } else if (pageName.Contains("Page_MonthlyCampaignDisplay")) {
            if (g_refreshTotd) {
                g_refreshTotd = false;
                warn("refreshing totd page");
                RefreshLayer(Layer);
            }

            @CampaignDisplay = Layer;
            break;

        } else if (pageName.Contains("Page_RoomMapListDisplay")) {
            if (g_refreshRoom) {
                g_refreshRoom = false;
                warn("refreshing room page");
                RefreshLayer(Layer);
            }

            @CampaignDisplay = Layer;
            break;

        } else if (pageName.Contains("Page_TOTDChannelDisplay")) {
            if (g_refreshLiveTotd) {
                g_refreshLiveTotd = false;
                warn("refreshing live totd page");
                RefreshLayer(Layer);
            }

            @CampaignDisplay = Layer;
            break;
        }
    }

    if (CampaignDisplay is null) {
        return;
    }

    auto profileFrame = cast<CGameManialinkFrame>(CampaignDisplay.LocalPage.GetFirstChild("frame-profile"));
    if (true
        and profileFrame !is null
        and profileFrame.Visible
    ) {
        return;
    }

    auto locked = cast<CGameManialinkQuad>(
        CampaignDisplay.LocalPage.GetFirstChild("trackmania-map-rankings_quad-lock")
    );
    if (true
        and locked !is null
        and locked.Visible
    ) {
        return;
    }

    auto medalFrame = cast<CGameManialinkFrame>(
        CampaignDisplay.LocalPage.GetFirstChild("trackmania-map-rankings_frame-medal")
    );
    if (false
        or medalFrame is null
        or !medalFrame.Visible
    ) {
        return;
    }

    auto mapRankingsFrame = cast<CGameManialinkFrame>(CampaignDisplay.LocalPage.GetFirstChild("frame-map-rankings"));
    if (mapRankingsFrame is null) {
        return;
    }

    string[]@ infos = mapRankingsFrame.DataAttributeGet(DATA_ATTR_NAME).Split(',');
    if (false
        or infos.Length != NB_INFOS
        or infos[0].Length == 0  // uid
        or infos[1].Length == 0  // type
    ) {
        return;
    }

    g_mapType = MapType::Race;
    if (infos[1] == "TrackMania\\TM_Stunt") {
        g_mapType = MapType::Stunt;
    } else if (infos[1] == "TrackMania\\TM_Platform") {
        g_mapType = MapType::Platform;
    }

    const vec2 screenSize = Display::GetSize();
    if (g_screenSize != screenSize) {
        g_screenSize = screenSize;
        SetValues();
        trace("rescaling values");
    }

    const string timeStr = cast<CGameManialinkLabel>(
        medalFrame.GetFirstChild("trackmania-map-rankings_label-player-time")
    ).Value;
    const bool noTime = timeStr.Length == 0;

    NextMedal next = NextMedal::Unset;
    auto nextMedalFrame = cast<CGameManialinkFrame>(
        medalFrame.GetFirstChild("trackmania-map-rankings_frame-next-medal")
    );
    if (!noTime) {
        if (nextMedalFrame.Visible) {
            const string img = cast<CGameManialinkQuad>(
                nextMedalFrame.GetFirstChild("trackmania-map-rankings_quad-medal")
            ).ImageUrl;
            next = NextMedal(string("BSGN").IndexOf(img.SubStr(img.IndexOf("Medal_") + 6, 1)));

        } else {
            if (g_mapType == MapType::Stunt) {
                next = UnFormatTime(timeStr) >= Text::ParseInt(infos[2]) ? NextMedal::All : NextMedal::Author;
            } else {
                next = UnFormatTime(timeStr) <= Text::ParseInt(infos[2]) ? NextMedal::All : NextMedal::Author;
            }
        }
    }

    if (next == NextMedal::Unset) {
        if (nextMedalForBronzeUnplayed) {
            nextMedalFrame.Visible = true;
            cast<CGameManialinkQuad>(nextMedalFrame.GetFirstChild("trackmania-map-rankings_quad-medal")).ImageUrl
                = "file://Media/Manialinks/Nadeo/Trackmania/Menus/Medals/Medal_Bronze.dds";
            cast<CGameManialinkLabel>(nextMedalFrame.GetFirstChild("trackmania-map-rankings_label-medal-time")).Value
                = FormatTime(infos[5]);

        } else if (noTime) {
            nextMedalFrame.Visible = false;
        }

    } else if (next == NextMedal::Author) {
        if (nextMedalForAuthor) {
            nextMedalFrame.Visible = true;
            cast<CGameManialinkQuad>(nextMedalFrame.GetFirstChild("trackmania-map-rankings_quad-medal")).ImageUrl
                = "file://Media/Manialinks/Nadeo/Trackmania/Menus/Medals/Medal_Nadeo.dds";
            cast<CGameManialinkLabel>(nextMedalFrame.GetFirstChild("trackmania-map-rankings_label-medal-time")).Value
                = FormatTime(infos[2]);

        } else {
            nextMedalFrame.Visible = false;
        }
    }

    const bool[] medalsToShow = {
        showBronze and !(noTime and nextMedalForBronzeUnplayed),
        showSilver,
        showGold,
        showAuthor
    };
    int[] medals;

    for (int i = 3; i >= 0; i--) {
        if (true
            and medalsToShow[i]
            and (false
                or !hideIfBeaten
                or next <= i
            )
            and (false
                or !nextMedalFrame.Visible
                or next != i
            )
        ) {
            medals.InsertLast(3 - i);
        }
    }

    if (reverseMedalOrder) {
        medals.Reverse();
    }

    for (uint i = 0; i < medals.Length; i++) {
        if (true
            and !hideIfBeaten
            and dimIfBeaten
            and next > int(reverseMedalOrder ? i : medals.Length - 1 - i)
        ) {
            DrawMedal(FormatTime(infos[medals[i] + 2]), g_nvgMedals[medals[i]], i, noTime, true);
        } else {
            DrawMedal(FormatTime(infos[medals[i] + 2]), g_nvgMedals[medals[i]], i, noTime);
        }
    }

    if (true
        and showDelta
        and (false
            or next < NextMedal::Author
            or (true
                and next == NextMedal::Author
                and nextMedalForAuthor
            )
        )
    ) {
        if (next != NextMedal::Unset) {
            DrawDelta(UnFormatTime(timeStr), Text::ParseInt(infos[5 - next]));

        } else if (true
            and g_mapType == MapType::Stunt
            and nextMedalForBronzeUnplayed
        ) {
            DrawDelta(UnFormatTime(timeStr), Text::ParseInt(infos[5]));
        }
    }
}
