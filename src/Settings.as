[Setting category="General" name="Enabled" description="'Next Medal' may still appear temporarily after disabling"]
bool enabled = true;

[Setting category="General" name="Text shadows"]
bool shadows = true;


[Setting category="Menu" name="Show author"]
bool showAuthor = true;

[Setting category="Menu" name="Show gold"]
bool showGold = false;

[Setting category="Menu" name="Show silver"]
bool showSilver = false;

[Setting category="Menu" name="Show bronze"]
bool showBronze = false;

[Setting category="Menu" name="Reverse medal order"]
bool reverseMedalOrder = false;

[Setting category="Menu" name="Hide medal if beaten"]
bool hideIfBeaten = true;

[Setting category="Menu" name="Dim medal if beaten" enableif="!hideIfBeaten"]
bool dimIfBeaten = false;


[Setting category="Next Medal" name="Show for author medal"]
bool nextMedalForAuthor = true;

[Setting category="Next Medal" name="Show for bronze medal when unplayed"]
bool nextMedalForBronzeUnplayed = false;

[Setting category="Next Medal" name="Show delta" afterrender="RenderDeltaSettings"]
bool showDelta = true;

[Setting category="Next Medal" hidden] bool relativeDeltaColor = false;
[Setting category="Next Medal" hidden] vec3 deltaColor         = vec3(0.85f, 0.0f,  0.2f);
[Setting category="Next Medal" hidden] vec3 deltaColor1        = vec3(0.8f,  0.1f,  1.0f);
[Setting category="Next Medal" hidden] vec3 deltaColor2        = vec3(0.0f,  0.8f,  1.0f);
[Setting category="Next Medal" hidden] vec3 deltaColor3        = vec3(0.35f, 0.7f,  0.1f);
[Setting category="Next Medal" hidden] vec3 deltaColor4        = vec3(1.0f,  0.35f, 0.0f);
[Setting category="Next Medal" hidden] vec3 deltaColor5        = vec3(0.85f, 0.0f,  0.2f);

void RenderDeltaSettings() {
    UI::BeginDisabled(!showDelta);
    UI::Indent(20.0f);

    UI::BeginDisabled(relativeDeltaColor);
    deltaColor = UI::InputColor3("Delta color", deltaColor);
    UI::EndDisabled();

    relativeDeltaColor = UI::Checkbox("Use relative delta colors", relativeDeltaColor);
    UI::BeginDisabled(!relativeDeltaColor);
    UI::Indent(20.0f);

    const float w = UI::GetContentRegionAvail().x - UI::GetScale() * 350.0f;
    UI::SetNextItemWidth(w);
    deltaColor1 = UI::InputColor3("Within 0.1s, 1,000 points, or 1 respawn", deltaColor1);
    UI::SetNextItemWidth(w);
    deltaColor2 = UI::InputColor3("Within 0.5s, 5,000 points, or 5 respawns", deltaColor2);
    UI::SetNextItemWidth(w);
    deltaColor3 = UI::InputColor3("Within 1.0s, 10,000 points, or 10 respawns", deltaColor3);
    UI::SetNextItemWidth(w);
    deltaColor4 = UI::InputColor3("Within 5.0s, 50,000 points, or 50 respawns", deltaColor4);
    UI::SetNextItemWidth(w);
    deltaColor5 = UI::InputColor3("Worse", deltaColor5);

    UI::Indent(-20.0f);
    UI::EndDisabled();

    UI::Indent(-20.0f);
    UI::EndDisabled();
}
