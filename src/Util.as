enum MapType {
    Race,
    Stunt,
    Platform,
}

enum NextMedal {
    Unset  = -1,
    Bronze = 0,
    Silver = 1,
    Gold   = 2,
    Author = 3,
    All    = 10
}

void DrawDelta(const int time, const int nextMedalTime) {
    const int delta = Math::Abs(time - nextMedalTime);
    string text;
    switch (g_mapType) {
        case MapType::Race:
            text = "+" + FormatTime(delta);
            break;
        case MapType::Stunt:
            text = "-" + FormatScore(delta);
            break;
        case MapType::Platform:
            text = "+" + delta;
            break;
    }

    nvg::BeginPath();
    nvg::FontFace(g_nvgFont);
    nvg::FontSize(g_fontSizeDelta);
    nvg::Translate(g_mapType == MapType::Race ? g_coordsDeltaRace : g_coordsDeltaStuntPlatform);
    nvg::SkewX(SKEW_ANGLE);
    if (shadows) {
        nvg::FontBlur(3.0f);
        nvg::FillColor(vec4(vec3(), 1.0f));
        nvg::Text(vec2(3.0f), text);
        nvg::FontBlur(0.0f);
    }
    if (relativeDeltaColor) {
        int d1 = 1;
        int d2 = 5;
        int d3 = 10;
        int d4 = 50;
        switch (g_mapType) {  // intentional fallthrough
            case MapType::Stunt: d1 *= 10;  d2 *= 10;  d3 *= 10;  d4 *= 10;
            case MapType::Race:  d1 *= 100; d2 *= 100; d3 *= 100; d4 *= 100;
        }
        vec3 col;
        if (delta <= d1) {
            col = deltaColor1;
        } else if (delta <= d2) {
            col = deltaColor2;
        } else if (delta <= d3) {
            col = deltaColor3;
        } else if (delta <= d4) {
            col = deltaColor4;
        } else {
            col = deltaColor5;
        }
        nvg::FillColor(vec4(col, 1.0f));
    } else {
        nvg::FillColor(vec4(deltaColor, 1.0f));
    }
    nvg::Text(vec2(), text);
    nvg::ClosePath();
}

void DrawMedal(
    const string&in text,
    nvg::Texture@   medal,
    const int       medalIndex = 0,
    const bool      background = false,
    const bool      dim        = false
) {
    nvg::FontFace(g_nvgFont);
    nvg::FontSize(g_fontSize);
    g_textWidth = nvg::TextBounds(text).x;

    const vec2 bounds = vec2(g_medalSize + g_medalPadding + g_textWidth, Math::Max(g_medalSize, g_textHeight));
    nvg::Translate(g_coords + vec2(medalIndex * -5.0f, medalIndex * g_spacing) - bounds * 0.5f);

    if (background) {
        nvg::BeginPath();
        nvg::SkewX(SKEW_ANGLE);
        nvg::FillPaint(nvg::BoxGradient(
            vec2(),
            bounds * 1.03f,
            30.0f,
            80.0f,
            vec4(vec3(), 0.7f),
            vec4()
        ));
        nvg::Fill();
        nvg::SkewX(-SKEW_ANGLE);
        nvg::ClosePath();
    }

    nvg::BeginPath();
    nvg::FillPaint(nvg::TexturePattern(
        vec2(0.0f, (bounds.y - g_medalSize) * 0.5f),
        vec2(g_medalSize),
        0.0f,
        medal,
        dim ? 0.5f : 1.0f
    ));
    nvg::Fill();
    nvg::ClosePath();

    nvg::BeginPath();
    nvg::Translate(vec2(g_medalSize + g_medalPadding, g_textHeight + (bounds.y - g_textHeight) * 0.5f));
    nvg::SkewX(SKEW_ANGLE);
    if (shadows) {
        nvg::FontBlur(3.0f);
        nvg::FillColor(vec4(vec3(), 1.0f));
        nvg::Text(vec2(3.0f), text);
        nvg::FontBlur(0.0f);
    }
    nvg::FillColor(vec4(dim ? 0.5f : 1.0f));
    nvg::Text(vec2(), text);
    nvg::ClosePath();

    nvg::ResetTransform();
}

string FormatScore(const int64 score) {
    const string s = tostring(score);

    if (score < 1000) {
        return s;
    }

    string result;

    for (int i = 0; i < s.Length; i++) {
        if (true
            and i > 0
            and (s.Length - i) % 3 == 0
        ) {
            result += " ";
        }

        result += s.SubStr(i, 1);
    }

    return result;
}

string FormatTime(const int64 time) {
    return (time < 600000 ? "0" : "") + Time::Format(time);
}

string FormatTime(const string&in timeString) {
    switch (g_mapType) {
        case MapType::Race:
            return FormatTime(Text::ParseInt64(timeString));

        case MapType::Stunt:
            return FormatScore(Text::ParseInt64(timeString)) + " POINTS";

        case MapType::Platform:
            return timeString + " RESPAWNS";

        default:  // theoretically impossible
            return timeString;
    }
}

int PatchLayer(CGameUILayer@ Layer, const string&in mapInfoName) {
    if (Layer.ManialinkPageUtf8.IndexOf(DATA_ATTR_NAME) != -1) {
        return -2;
    }

    const int index = Layer.ManialinkPageUtf8.IndexOf(
        (mapInfoName == "livetotd" ? "State.MapRankings = " : "") + "Trackmania_MapRankings::UpdateMapRanking"
    );
    if (index == -1) {
        return -1;
    }

    string name;
    if (mapInfoName == "room") {
        name = "MapData";
    } else if (mapInfoName == "livetotd") {
        name = "State.DailyMap.Map";
    } else {
        name = mapInfoName;
    }

    Layer.ManialinkPageUtf8 = Layer.ManialinkPageUtf8.SubStr(0, index)
        + (mapInfoName == "room"
            ? "declare LibCampaignStruct_K_Map MapData = _State.MapList.get(MapUid, LibCampaignStruct_K_Map {});\n\t"
            : ""
        )
        + '_State.Controls.Frame_MapRankings.DataAttributeSet(\n\t\t"'
        + DATA_ATTR_NAME + '",\n\t\t"" ^ '
        + name + '.Uid ^ "," ^ '
        + name + '.Type ^ "," ^ '
        + name + '.AuthorTime ^ "," ^ '
        + name + '.GoldTime ^ "," ^ '
        + name + '.SilverTime ^ "," ^ '
        + name + ".BronzeTime\n\t);\n\n\t"
        + Layer.ManialinkPageUtf8.SubStr(index, Layer.ManialinkPageUtf8.Length - index)
    ;

    return index;
}

void PatchLayersAsync() {
    auto App = cast<CTrackMania>(GetApp());

    while (false
        or App.MenuManager is null
        or App.MenuManager.MenuCustom_CurrentManiaApp is null
        or App.MenuManager.MenuCustom_CurrentManiaApp.UILayers.Length < 40
    ) {
        yield();
    }

    const uint TO_PATCH = 5;
    uint patched = 0;

    int start, end;
    string pageName;
    CGameUILayer@ Layer;

    for (uint i = 0; i < App.MenuManager.MenuCustom_CurrentManiaApp.UILayers.Length; i++) {
        if (patched >= TO_PATCH) {
            break;
        }

        @Layer = App.MenuManager.MenuCustom_CurrentManiaApp.UILayers[i];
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

        } else if (pageName.Contains("Page_RoomCampaignDisplay")) {
            switch (PatchLayer(Layer, "MapData")) {
                case -2:
                    trace("live campaign layer already patched");
                    break;
                case -1:
                    warn("failed patching live campaign layer");
                    break;
                default:
                    print("patched live campaign layer");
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

        } else if (pageName.Contains("Page_RoomMapListDisplay")) {
            switch (PatchLayer(Layer, "room")) {
                case -2:
                    trace("room layer already patched");
                    break;
                case -1:
                    warn("failed patching room layer");
                    break;
                default:
                    print("patched room layer");
                    patched++;
            }

        } else if (pageName.Contains("Page_TOTDChannelDisplay")) {
            switch (PatchLayer(Layer, "livetotd")) {
                case -2:
                    trace("live totd layer already patched");
                    break;
                case -1:
                    warn("failed patching live totd layer");
                    break;
                default:
                    print("patched live totd layer");
                    patched++;
            }
        }
    }

    if (patched < TO_PATCH) {
        warn("patched " + patched + " layer(s), expected to do " + TO_PATCH);
    }
}

void RefreshLayer(CGameUILayer@ Layer) {
    MwFastBuffer<wstring> data;
    data.Add("Router_EnteringRoute");

    cast<CTrackMania>(GetApp()).MenuManager.MenuCustom_CurrentManiaApp.LayerCustomEvent(
        Layer,
        "Router_AddPendingEvent",
        data
    );
}

void SetValues() {
    const vec2  size      = Display::GetSize();
    const vec2  newCenter = size * 0.5f;
    const float ratio     = size.x / Math::Max(1.0f, size.y);
    vec2        scaling   = vec2(size.x / 1920.0f, size.y / 1080.0f);

    if (ratio < STANDARD_RATIO) {
        scaling.y = scaling.x;
    } else if (ratio > STANDARD_RATIO) {
        scaling.x = scaling.y;
    }

    g_coords                   = COORDS * scaling + newCenter;
    g_coordsDeltaRace          = DELTA_COORDS * scaling + newCenter;
    g_coordsDeltaStuntPlatform = (DELTA_COORDS + vec2(65.0f, 0.0f)) * scaling + newCenter;
    g_medalSize                = scaling.x * 32.0f;
    g_medalPadding             = MEDAL_PADDING * scaling.x;
    g_fontSize                 = int(FONT_SIZE * scaling.y);
    g_fontSizeDelta            = int(FONT_SIZE_DELTA * scaling.y);
    g_textHeight               = g_fontSize * 0.72f;
    g_spacing                  = Math::Max(g_textHeight, g_medalSize) * 1.1f;
}

int64 UnFormatTime(const string&in formattedString) {
    switch (g_mapType) {
        case MapType::Race:
            return Time::ParseRelativeTime(formattedString);

        case MapType::Stunt: {
            if (formattedString == "-") {
                return 0;
            }

            string[]@ parts = formattedString.Split("\u0091");
            return parts.Length == 3 ? Text::ParseInt(parts[2].Replace(" ", "")) : 0;
        }

        case MapType::Platform: {
            string[]@ parts = formattedString.Split("\u0091");
            return parts.Length == 3 ? Text::ParseInt(parts[2]) : 0;
        }

        default:
            return -1;
    }
}
