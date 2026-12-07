const vec2   CENTER_COORDS       = vec2(620.0f, 183.0f);
const vec2   CENTER_COORDS_DELTA = vec2(680.0f, 340.0f);
const string DATA_ATTR_NAME      = "patchedcustommedalinfo";
const int    FONT_SIZE           = 35;
const int    FONT_SIZE_DELTA     = 30;
const float  MEDAL_SIZE          = 32.0f;
const float  MEDAL_PADDING       = 3.0f;
const int    NB_INFOS            = 5;
const float  SKEW_ANGLE          = -0.21f;

bool            campaignRefreshNeeded = true;
vec2            coords;
vec2            coordsDelta;
int             fontSize;
int             fontSizeDelta;
float           medalPadding;
float           medalSize;
nvg::Font       nvgFont;
nvg::Texture@[] nvgMedals;
vec2            screenSize;
float           spacing;
float           textHeight;
float           textWidth;
bool            totdRefreshNeeded     = true;

void Main() {
    FindAndPatchLayersAsync();

    screenSize = Display::GetSize();
    InitLengths();

    nvgFont = nvg::LoadFont("DroidSans-Bold.ttf");
    nvgMedals.InsertLast(nvg::LoadTexture("assets/medal_author.png", nvg::TextureFlags::GenerateMipmaps));
    nvgMedals.InsertLast(nvg::LoadTexture("assets/medal_gold.png",   nvg::TextureFlags::GenerateMipmaps));
    nvgMedals.InsertLast(nvg::LoadTexture("assets/medal_silver.png", nvg::TextureFlags::GenerateMipmaps));
    nvgMedals.InsertLast(nvg::LoadTexture("assets/medal_bronze.png", nvg::TextureFlags::GenerateMipmaps));
}

void OnSettingsChanged() {
    if (true
        and showAuthor
        and showGold
        and showSilver
        and showBronze
        and !hideIfNext
    ) {
        UI::ShowNotification(
            "Warning: Too many medals",
            "Displaying 4 medals conflicts with 'Next Medal' message.",
            vec4(0.4f, 0.0f, 0.0f, 1.0f),
            2000
        );
    }
}

void Render() {
    // most of the UI checks here come from NaNInf's ChampionMedals
    auto App = cast<CTrackMania>(GetApp());
    if (false
        or App.Network.ClientManiaAppPlayground !is null
        or App.MenuManager.MenuCustom_CurrentManiaApp is null
        or (true
            and App.LoadProgress !is null
            and App.LoadProgress.State != NGameLoadProgress::EState::Disabled
        )
    ) {
        return;
    }

    CGameUILayer@ mainUILayer;
    CGameUILayer@ reportLayer;
    for (uint i = 0; i < App.MenuManager.MenuCustom_CurrentManiaApp.UILayers.Length; i++){
        CGameUILayer@ Layer = App.MenuManager.MenuCustom_CurrentManiaApp.UILayers[i];
        if (!Layer.IsVisible) {
            continue;
        }

        string header = Layer.ManialinkPageUtf8.SubStr(0, 100);
        if (header.IndexOf('"Overlay_ReportSystem"') != -1) {
            @reportLayer = Layer;
        }

        if (header.IndexOf('"Page_CampaignDisplay"') != -1) {
            @mainUILayer = Layer;
            if (campaignRefreshNeeded) {
                RefreshPage(App, Layer);
                campaignRefreshNeeded = false;
            }
            break;
        }

        if (header.IndexOf('"Page_MonthlyCampaignDisplay"') != -1) {
            @mainUILayer = Layer;
            if (totdRefreshNeeded) {
                RefreshPage(App, Layer);
                totdRefreshNeeded = false;
            }
            break;
        }
    }

    if (mainUILayer is null) {
        return;
    }

    if (reportLayer !is null) {
        auto reportFrame = cast<CGameManialinkFrame>(reportLayer.LocalPage.GetFirstChild("frame-report-system"));
        if (true
            and reportFrame !is null
            and reportFrame.Visible
        ) {
            return;
        }
    }

    auto profileFrame = cast<CGameManialinkFrame>(mainUILayer.LocalPage.GetFirstChild("frame-profile"));
    if (true
        and profileFrame !is null
        and profileFrame.Visible
    ) {
        return;
    }

    auto locked = cast<CGameManialinkQuad>(mainUILayer.LocalPage.GetFirstChild("trackmania-map-rankings_quad-lock"));
    if (true
        and locked !is null
        and locked.Visible
    ) {
        return;
    }

    auto medalFrame = cast<CGameManialinkFrame>(mainUILayer.LocalPage.GetFirstChild("trackmania-map-rankings_frame-medal"));
    if (false
        or medalFrame is null
        or !medalFrame.Visible
    ) {
        return;
    }

    auto mapRankingsFrame = cast<CGameManialinkFrame>(mainUILayer.LocalPage.GetFirstChild("frame-map-rankings"));
    if (mapRankingsFrame is null) {
        return;
    }

    string[]@ infos = mapRankingsFrame.DataAttributeGet(DATA_ATTR_NAME).Split(',');
    if (false
        or infos.Length != NB_INFOS
        or infos[0].Length == 0  // uid
    ) {
        return;
    }

    // Rescale to correct res if changed
    if (screenSize != Display::GetSize()){
        screenSize = Display::GetSize();
        InitLengths();
        trace("Rescaling lengths");
    }

    string timeStr = cast<CGameManialinkLabel>(medalFrame.GetFirstChild("trackmania-map-rankings_label-player-time")).Value;
    // if no time is set, we draw a translucid background behind the medals for better reading
    bool noTime = timeStr == "";

    // setting next medal
    int nextMedal = -1;  // -1 = unset, 0 = bronze, 1 = silver, 2 = gold, 3 = AT, 10 = all
    auto nextMedalFrame = cast<CGameManialinkFrame>(medalFrame.GetFirstChild("trackmania-map-rankings_frame-next-medal"));
    if (!noTime) {
        if (nextMedalFrame.Visible) {
            string img = cast<CGameManialinkQuad>(nextMedalFrame.GetFirstChild("trackmania-map-rankings_quad-medal")).ImageUrl;
            string nextMedalString = img.SubStr(img.IndexOf("Medal_") + 6, 1);
            nextMedal = string("BSGN").IndexOf(nextMedalString);

        } else {
            nextMedal = UnFormatTime(timeStr) <= Text::ParseInt(infos[1]) ? 10 : 3;
        }
    }

    // next medal for AT
    if (nextMedal == 3) {
        if (nextMedalForAuthor) {
            nextMedalFrame.Visible = true;
            // cast<CGameManialinkQuad>(nextMedalFrame.GetFirstChild("trackmania-map-rankings_quad-medal")).ImageUrl = "file://Media/Manialinks/Nadeo/Trackmania/Menus/Medals/3_Medal_Nadeo_Small.dds";
            cast<CGameManialinkQuad>(nextMedalFrame.GetFirstChild("trackmania-map-rankings_quad-medal")).ImageUrl = "file://Media/Manialinks/Nadeo/Trackmania/Menus/Medals/Medal_Nadeo.dds";
            cast<CGameManialinkLabel>(nextMedalFrame.GetFirstChild("trackmania-map-rankings_label-medal-time")).Value = FormatTime(infos[1]);

        } else {
            nextMedalFrame.Visible = false;
        }
    }

    // select medals to draw
    int[] medals;
    bool[] medalsToShow = { showBronze, showSilver, showGold, showAuthor };
    for (int i = 3; i >= 0; i--) {
        if (true
            and medalsToShow[i]
            and (false
                or !hideIfBeaten
                or nextMedal <= i
            )
            and (false
                or !nextMedalFrame.Visible
                or !hideIfNext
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
        DrawMedal(FormatTime(infos[medals[i] + 1]), nvgMedals[medals[i]], i, noTime);
    }

    if (true
        and showDelta
        and nextMedal >= 0
        and (false
            or nextMedal <= 2
            or (true
                and nextMedal == 3
                and nextMedalForAuthor
            )
        )
    ) {
        DrawDelta(UnFormatTime(timeStr), Text::ParseInt(infos[4 - nextMedal]));
    }
}

void DrawDelta(const int time, const int nextMedalTime) {
    int delta = time - nextMedalTime;
    string str = "+" + Time::Format(delta);

    nvg::BeginPath();
    nvg::FontFace(nvgFont);
    nvg::FontSize(fontSizeDelta);
    nvg::Translate(coordsDelta);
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
void DrawMedal(const string&in str, nvg::Texture@ medal, const int medalIndex = 0, const bool drawBackground = false) {
    vec2 totalBounds = vec2(medalSize + medalPadding + textWidth, Math::Max(medalSize, textHeight));
    nvg::Translate(coords + vec2(-5.0f * medalIndex, medalIndex * spacing) - 0.5f * totalBounds);

    if (drawBackground) {
        nvg::BeginPath();
        vec2 bgBounds = totalBounds + vec2(nvg::TextBounds(str).x - textWidth, 0.0f);
        nvg::FillPaint(nvg::BoxGradient(0.1f * bgBounds, 0.9f * bgBounds, 5.0f, 30.0f, vec4(vec3(), 0.7f), vec4()));
        nvg::Fill();
        nvg::ClosePath();
    }

    vec2 medalPos = vec2(0.0f, totalBounds.y / 2.0f - medalSize / 2.0f);
    vec2 medalBounds = vec2(medalSize);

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
    nvg::FontFace(nvgFont);
    nvg::FontSize(fontSize);

    nvg::Translate(vec2(medalSize + 3.0f, textHeight + totalBounds.y / 2.0f - textHeight / 2.0f));
    nvg::SkewX(SKEW_ANGLE);

    if (shadows) {
        nvg::FillColor(vec4(vec3(), 1.0f));
        nvg::FontBlur(3.0f);
        nvg::Text(vec2(3.0f), str);
    }

    nvg::FillColor(vec4(1.0f));
    nvg::FontBlur(0.0f);
    nvg::Text(vec2(), str);

    nvg::ClosePath();
    nvg::ResetTransform();
}

void FindAndPatchLayersAsync() {
    auto App = cast<CTrackMania>(GetApp());

    while (false
        or App.MenuManager is null
        or App.MenuManager.MenuCustom_CurrentManiaApp is null
        or App.MenuManager.MenuCustom_CurrentManiaApp.UILayers.Length < 40
    ) {
        yield();
    }

    int start, end;
    string pageName;

    uint patched = 0;

    for (uint i = 0; i < App.MenuManager.MenuCustom_CurrentManiaApp.UILayers.Length; i++) {
        if (patched >= 2) {
            break;
        }

        CGameUILayer@ Layer = App.MenuManager.MenuCustom_CurrentManiaApp.UILayers[i];
        if (false
            or Layer is null
            or Layer.LocalPage is null
            or Layer.IsVisible  // patching will fail if layer is visible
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

        if (pageName.Contains("Page_CampaignDisplay")) {
            switch (PatchLayer(Layer, "MapData")) {
                case -2:
                    trace("campaign layer already patched");
                    break;
                case -1:
                    warn("failed patching campaign layer");
                    break;
                default:
                    print("patched campaign layer");
                    patched++;
            }

        } else if (pageName.Contains("Page_MonthlyCampaignDisplay")) {
            switch (PatchLayer(Layer, "_DailyMap.Map")) {
                case -2:
                    trace("totd layer already patched");
                    break;
                case -1:
                    warn("failed patching totd layer");
                    break;
                default:
                    print("patched totd layer");
                    patched++;
            }
        }
    }

    if (patched < 2) {
        warn("patched " + patched + " layers (expected to do 2)");
    }
}

string FormatTime(const string&in timeString) {
    return Time::Format(Text::ParseInt(timeString));
}

void InitLengths() {
    float w = Display::GetWidth();
    float h = Display::GetHeight();
    float xs = w / 1920.0f;
    float ys = h / 1080.0f;

    if (w / h < 16.0f / 9.0f) {
        ys = xs;
    } else if (w / h > 16.0f / 9.0f) {
        xs = ys;
    }

    vec2 scaling = vec2(xs, ys);
    vec2 newCenter = vec2(w / 2.0f, h / 2.0f);

    coords = CENTER_COORDS * scaling + newCenter;
    coordsDelta = CENTER_COORDS_DELTA * scaling + newCenter;
    medalSize = MEDAL_SIZE * xs;
    medalPadding = MEDAL_PADDING * xs;

    fontSize = int(FONT_SIZE * ys);
    fontSizeDelta = int(FONT_SIZE_DELTA * ys);
    nvg::FontFace(nvgFont);
    nvg::FontSize(fontSize);
    textWidth = nvg::TextBounds("0:00.000").x;
    textHeight = 0.72f * fontSize;
    spacing = Math::Max(textHeight, medalSize) * 1.1f;
}

int PatchLayer(CGameUILayer@ Layer, const string&in mapInfoName) {
    if (Layer.ManialinkPageUtf8.IndexOf(DATA_ATTR_NAME) != -1) {
        return -2;
    }

    int index = Layer.ManialinkPageUtf8.IndexOf("Trackmania_MapRankings::UpdateMapRanking");
    if (index == -1) {
        return -1;
    }

    Layer.ManialinkPageUtf8 = Layer.ManialinkPageUtf8.SubStr(0, index)
        + "/// added by 'Medals In Menu' Openplanet plugin\n"
        + '\t_State.Controls.Frame_MapRankings.DataAttributeSet(\n\t\t"'
        + DATA_ATTR_NAME + '",\n\t\t"" ^ '
        + mapInfoName + '.Uid ^ "," ^ '
        + mapInfoName + '.AuthorTime ^ "," ^ '
        + mapInfoName + '.GoldTime ^ "," ^ '
        + mapInfoName + '.SilverTime ^ "," ^ '
        + mapInfoName + ".BronzeTime\n\t);\n\n\t"
        + Layer.ManialinkPageUtf8.SubStr(index, Layer.ManialinkPageUtf8.Length - index)
    ;

    return index;
}

// Triggers refresh of the ML page. If we don't do this, the page only loads properly on the second render ILOVEMANIALINKPAGES
void RefreshPage(CTrackMania@ App, CGameUILayer@ Layer) {
    MwFastBuffer<wstring> Data;
    Data.Add("Router_EnteringRoute");
    App.MenuManager.MenuCustom_CurrentManiaApp.LayerCustomEvent(Layer, "Router_AddPendingEvent", Data);
}

int UnFormatTime(const string&in formattedString) {
    return Time::ParseRelativeTime(formattedString);
}
