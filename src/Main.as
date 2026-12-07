const vec2   CENTER_COORDS       = vec2(620.0f, 183.0f);
const vec2   CENTER_COORDS_DELTA = vec2(640.0f, 339.0f);
const string DATA_ATTR_NAME      = "MedalsInMenuData";
const int    FONT_SIZE           = 35;
const int    FONT_SIZE_DELTA     = 30;
const float  MEDAL_SIZE          = 32.0f;
const float  MEDAL_PADDING       = 3.0f;
const int    NB_INFOS            = 6;
const float  SKEW_ANGLE          = -0.21f;

bool                  campaignRefreshNeeded = true;
vec2                  coords;
vec2                  coordsDeltaRace;
vec2                  coordsDeltaStuntPlatform;
int                   fontSize;
int                   fontSizeDelta;
MwFastBuffer<wstring> layerRefreshData;
MapType               mapType               = MapType::Race;
float                 medalPadding;
float                 medalSize;
nvg::Font             nvgFont;
nvg::Texture@[]       nvgMedals;
vec2                  screenSize;
float                 spacing;
float                 textHeight;
float                 textWidth;
bool                  totdRefreshNeeded     = true;

void Main() {
    layerRefreshData.Add("Router_EnteringRoute");

    screenSize = Display::GetSize();

    InitLengths();

    nvgFont = nvg::LoadFont("Montserrat-Bold.ttf");

    nvgMedals.InsertLast(nvg::LoadTexture("assets/medal_author.png", nvg::TextureFlags::GenerateMipmaps));
    nvgMedals.InsertLast(nvg::LoadTexture("assets/medal_gold.png",   nvg::TextureFlags::GenerateMipmaps));
    nvgMedals.InsertLast(nvg::LoadTexture("assets/medal_silver.png", nvg::TextureFlags::GenerateMipmaps));
    nvgMedals.InsertLast(nvg::LoadTexture("assets/medal_bronze.png", nvg::TextureFlags::GenerateMipmaps));

    PatchLayersAsync();
}

void Render() {
    auto App = cast<CTrackMania>(GetApp());

    if (false
        or layerRefreshData.Length == 0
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
            if (campaignRefreshNeeded) {
                warn("refreshing campaign page");

                App.MenuManager.MenuCustom_CurrentManiaApp.LayerCustomEvent(
                    Layer,
                    "Router_AddPendingEvent",
                    layerRefreshData
                );

                campaignRefreshNeeded = false;
            }

            @CampaignDisplay = Layer;
            break;

        } else if (pageName.Contains("Page_MonthlyCampaignDisplay")) {
            if (totdRefreshNeeded) {
                warn("refreshing totd page");

                App.MenuManager.MenuCustom_CurrentManiaApp.LayerCustomEvent(
                    Layer,
                    "Router_AddPendingEvent",
                    layerRefreshData
                );

                totdRefreshNeeded = false;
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

    auto locked = cast<CGameManialinkQuad>(CampaignDisplay.LocalPage.GetFirstChild("trackmania-map-rankings_quad-lock"));
    if (true
        and locked !is null
        and locked.Visible
    ) {
        return;
    }

    auto medalFrame = cast<CGameManialinkFrame>(CampaignDisplay.LocalPage.GetFirstChild("trackmania-map-rankings_frame-medal"));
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

    mapType = MapType::Race;
    if (infos[1] == "TrackMania\\TM_Stunt") {
        mapType = MapType::Stunt;
    } else if (infos[1] == "TrackMania\\TM_Platform") {
        mapType = MapType::Platform;
    }

    // Rescale to correct res if changed
    if (screenSize != Display::GetSize()) {
        screenSize = Display::GetSize();
        InitLengths();
        trace("Rescaling lengths");
    }

    const string timeStr = cast<CGameManialinkLabel>(medalFrame.GetFirstChild("trackmania-map-rankings_label-player-time")).Value;
    // if no time is set, we draw a translucid background behind the medals for better reading
    const bool noTime = timeStr.Length == 0;

    int nextMedal = -1;  // -1 = unset, 0 = bronze, 1 = silver, 2 = gold, 3 = AT, 10 = all
    auto nextMedalFrame = cast<CGameManialinkFrame>(medalFrame.GetFirstChild("trackmania-map-rankings_frame-next-medal"));
    if (!noTime) {
        if (nextMedalFrame.Visible) {
            string img = cast<CGameManialinkQuad>(nextMedalFrame.GetFirstChild("trackmania-map-rankings_quad-medal")).ImageUrl;
            string nextMedalString = img.SubStr(img.IndexOf("Medal_") + 6, 1);
            nextMedal = string("BSGN").IndexOf(nextMedalString);

        } else {
            if (mapType == MapType::Stunt) {
                nextMedal = UnFormatTime(timeStr) >= Text::ParseInt(infos[2]) ? 10 : 3;
            } else {
                nextMedal = UnFormatTime(timeStr) <= Text::ParseInt(infos[2]) ? 10 : 3;
            }
        }
    }

    if (nextMedal == -1) {
        if (nextMedalForBronzeUnplayed) {
            nextMedalFrame.Visible = true;
            cast<CGameManialinkQuad>(nextMedalFrame.GetFirstChild("trackmania-map-rankings_quad-medal")).ImageUrl
                = "file://Media/Manialinks/Nadeo/Trackmania/Menus/Medals/Medal_Bronze.dds";
            cast<CGameManialinkLabel>(nextMedalFrame.GetFirstChild("trackmania-map-rankings_label-medal-time")).Value
                = FormatTime(infos[5]);

        } else if (noTime) {
            nextMedalFrame.Visible = false;
        }

    } else if (nextMedal == 3) {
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
                or nextMedal <= i
            )
            and (false
                or !nextMedalFrame.Visible
                or nextMedal != i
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
            and nextMedal > (reverseMedalOrder ? i : medals.Length - 1 - i)
        ) {
            DrawMedal(FormatTime(infos[medals[i] + 2]), nvgMedals[medals[i]], i, noTime, true);
        } else {
            DrawMedal(FormatTime(infos[medals[i] + 2]), nvgMedals[medals[i]], i, noTime);
        }
    }

    if (true
        and showDelta
        and (false
            or nextMedal <= 2
            or (true
                and nextMedal == 3
                and nextMedalForAuthor
            )
        )
    ) {
        if (nextMedal >= 0) {
            DrawDelta(UnFormatTime(timeStr), Text::ParseInt(infos[5 - nextMedal]));
        } else if (true
            and mapType == MapType::Stunt
            and nextMedalForBronzeUnplayed
        ) {
            DrawDelta(UnFormatTime(timeStr), Text::ParseInt(infos[5]));
        }
    }
}

void DrawDelta(const int time, const int nextMedalTime) {
    const int delta = Math::Abs(time - nextMedalTime);
    string str;
    switch (mapType) {
        case MapType::Race:
            str = "+" + FormatTime(delta);
            break;
        case MapType::Stunt:
            str = "-" + FormatScore(delta);
            break;
        case MapType::Platform:
            str = "+" + delta;
            break;
    }

    nvg::BeginPath();
    nvg::FontFace(nvgFont);
    nvg::FontSize(fontSizeDelta);
    nvg::Translate(mapType == MapType::Race ? coordsDeltaRace : coordsDeltaStuntPlatform);
    nvg::SkewX(SKEW_ANGLE);

    if (shadows) {
        nvg::FillColor(vec4(vec3(), 1.0f));
        nvg::FontBlur(1.0f);
        nvg::Text(vec2(1.0f), str);
    }

    nvg::FillColor(vec4(vec3(), 0.8f));
    nvg::FontBlur(0.0f);
    nvg::Text(vec2(1.0f), str);

    // color depending on score
    vec4 color = vec4(0.85f, 0.03f, 0.18f, 1.0f);
    if (deltaColor == DeltaColor::RedYellowGreen) {
        int orange = 500;
        int green = 100;

        if (relativeDeltaColor) {
            orange = (500 * nextMedalTime) / 45000;
            green = (100 * nextMedalTime) / 45000;
        }

        if (true
            and delta <= orange
            and delta > green
        ) {
            color = vec4(0.9f, 0.4f, 0.13f, 1.0f);
        } else if (delta <= green) {
            color = vec4(0.0f, 0.50f, 0.31f, 1.0f);
        }

    } else if (deltaColor == DeltaColor::Black) {
        color = vec4(vec3(0.01f), 1.0f);
    }

    nvg::FillColor(color);
    nvg::FontBlur(0.0f);
    nvg::Text(vec2(), str);
    nvg::ClosePath();
}

// this part is inspired by Miss' LoadProgress and NaNInf's ChampionMedals
void DrawMedal(
    const string&in str,
    nvg::Texture@   medal,
    const int       medalIndex     = 0,
    const bool      drawBackground = false,
    const bool      dim            = false
) {
    nvg::FontFace(nvgFont);
    nvg::FontSize(fontSize);
    textWidth = nvg::TextBounds(str).x;

    const vec2 totalBounds = vec2(medalSize + medalPadding + textWidth, Math::Max(medalSize, textHeight));
    nvg::Translate(coords + vec2(-5.0f * medalIndex, medalIndex * spacing) - 0.5f * totalBounds);

    if (drawBackground) {
        nvg::BeginPath();
        const vec2 bgBounds = totalBounds + vec2(nvg::TextBounds(str).x - textWidth, 0.0f);
        nvg::FillPaint(nvg::BoxGradient(0.1f * bgBounds, 0.9f * bgBounds, 5.0f, 30.0f, vec4(vec3(), 0.7f), vec4()));
        nvg::Fill();
        nvg::ClosePath();
    }

    const vec2 medalPos = vec2(0.0f, totalBounds.y / 2.0f - medalSize / 2.0f);
    const vec2 medalBounds = vec2(medalSize);

    if (shadows) {
        nvg::BeginPath();
        nvg::FillPaint(nvg::RadialGradient(
            medalPos + medalBounds / 2.0f + vec2(3.0f),
            (0.5f * medalSize) / 2.0f,
            (0.95f * medalSize) / 2.0f,
            vec4(vec3(), 1.0f),
            vec4()
        ));
        nvg::Fill();
        nvg::ClosePath();
    }

    nvg::BeginPath();
    nvg::FillPaint(nvg::TexturePattern(medalPos, medalBounds, 0.0f, medal, 1.0f));
    nvg::Rect(medalPos, medalBounds);
    nvg::Fill();
    nvg::ClosePath();

    nvg::BeginPath();

    nvg::Translate(vec2(medalSize + 3.0f, textHeight + totalBounds.y / 2.0f - textHeight / 2.0f));
    nvg::SkewX(SKEW_ANGLE);

    if (shadows) {
        nvg::FillColor(vec4(vec3(), 1.0f));
        nvg::FontBlur(3.0f);
        nvg::Text(vec2(3.0f), str);
    }

    nvg::FillColor(vec4(dim ? 0.5f : 1.0f));
    nvg::FontBlur(0.0f);
    nvg::Text(vec2(), str);

    nvg::ClosePath();
    nvg::ResetTransform();
}

void InitLengths() {
    const float w = Display::GetWidth();
    const float h = Display::GetHeight();
    float xs = w / 1920.0f;
    float ys = h / 1080.0f;

    if (w / h < 16.0f / 9.0f) {
        ys = xs;
    } else if (w / h > 16.0f / 9.0f) {
        xs = ys;
    }

    const vec2 scaling = vec2(xs, ys);
    const vec2 newCenter = vec2(w / 2.0f, h / 2.0f);

    coords = CENTER_COORDS * scaling + newCenter;
    coordsDeltaRace = CENTER_COORDS_DELTA * scaling + newCenter;
    coordsDeltaStuntPlatform = (CENTER_COORDS_DELTA + vec2(65.0f, 0.0f)) * scaling + newCenter;
    medalSize = MEDAL_SIZE * xs;
    medalPadding = MEDAL_PADDING * xs;

    fontSize = int(FONT_SIZE * ys);
    fontSizeDelta = int(FONT_SIZE_DELTA * ys);
    nvg::FontFace(nvgFont);
    nvg::FontSize(fontSize);
    textHeight = 0.72f * fontSize;
    spacing = Math::Max(textHeight, medalSize) * 1.1f;
}
