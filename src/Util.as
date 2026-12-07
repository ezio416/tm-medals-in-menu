enum MapType {
    Race,
    Stunt,
    Platform,
}

string FormatTime(const int64 time) {
    return (time < 600000 ? "0" : "") + Time::Format(time);
}

string FormatTime(const string&in timeString) {
    switch (mapType) {
        case MapType::Race:
            return FormatTime(Text::ParseInt(timeString));

        case MapType::Stunt:
            return timeString + " POINTS";

        case MapType::Platform:
            return timeString + " RESPAWNS";

        default:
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

int64 UnFormatTime(const string&in formattedString) {
    switch (mapType) {
        case MapType::Race:
            return Time::ParseRelativeTime(formattedString);

        // case MapType::Stunt: {
        //     string[]@ parts = formattedString.Split("\u0091");
        //     if (parts.Length == 3) {
        //         return Text::ParseInt(parts[2].Replace(" ", ""));
        //     } else {
        //         return 0;
        //     }
        // }

        case MapType::Platform: {
            string[]@ parts = formattedString.Split("\u0091");
            if (parts.Length == 3) {
                return Text::ParseInt(parts[2]);
            } else {
                return 0;
            }
        }

        default:
            return -1;
    }
}
