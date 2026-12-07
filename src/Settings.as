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

[Setting category="Next Medal" name="Show delta"]
bool showDelta = true;
