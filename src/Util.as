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
    switch (mapType) {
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

    const int index = Layer.ManialinkPageUtf8.IndexOf("Trackmania_MapRankings::UpdateMapRanking");
    if (index == -1) {
        return -1;
    }

    Layer.ManialinkPageUtf8 = Layer.ManialinkPageUtf8.SubStr(0, index)
        + '_State.Controls.Frame_MapRankings.DataAttributeSet(\n\t\t"'
        + DATA_ATTR_NAME + '",\n\t\t"" ^ '
        + mapInfoName + '.Uid ^ "," ^ '
        + mapInfoName + '.Type ^ "," ^ '
        + mapInfoName + '.AuthorTime ^ "," ^ '
        + mapInfoName + '.GoldTime ^ "," ^ '
        + mapInfoName + '.SilverTime ^ "," ^ '
        + mapInfoName + ".BronzeTime\n\t);\n\n\t"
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

    uint patched = 0;

    int start, end;
    string pageName;
    CGameUILayer@ Layer;

    for (uint i = 0; i < App.MenuManager.MenuCustom_CurrentManiaApp.UILayers.Length; i++) {
        if (patched >= 2) {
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
        warn("patched " + patched + " layer(s), expected to do 2");
    }
}

void SetValues() {
    const vec2  size      = Display::GetSize();
    const vec2  newCenter = size * 0.5f;
    const float ratio     = size.x / size.y;
    float       xs        = size.x / 1920.0f;
    float       ys        = size.y / 1080.0f;

    if (ratio < STANDARD_RATIO) {
        ys = xs;
    } else if (ratio > STANDARD_RATIO) {
        xs = ys;
    }

    const vec2 scaling = vec2(xs, ys);

    coords                   = CENTER_COORDS * scaling + newCenter;
    coordsDeltaRace          = CENTER_COORDS_DELTA * scaling + newCenter;
    coordsDeltaStuntPlatform = (CENTER_COORDS_DELTA + vec2(65.0f, 0.0f)) * scaling + newCenter;
    medalSize                = MEDAL_SIZE * xs;
    medalPadding             = MEDAL_PADDING * xs;
    fontSize                 = int(FONT_SIZE * ys);
    fontSizeDelta            = int(FONT_SIZE_DELTA * ys);
    textHeight               = fontSize * 0.72f;
    spacing                  = Math::Max(textHeight, medalSize) * 1.1f;
}

int64 UnFormatTime(const string&in formattedString) {
    switch (mapType) {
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
