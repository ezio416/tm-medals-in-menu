[Setting category="Menu" name="Show Author"]
bool showAuthor = true;

[Setting category="Menu" name="Show Gold"]
bool showGold = false;

[Setting category="Menu" name="Show Silver"]
bool showSilver = false;

[Setting category="Menu" name="Show Bronze"]
bool showBronze = false;

[Setting category="Menu" name="Reverse Medal Order"]
bool reverseMedalOrder = false;

[Setting category="Menu" name="Hide medal if beaten"]
bool hideIfBeaten = true;


[Setting category="Next Medal" name="Show for Author medal"]
bool nextMedalForAuthor = true;

[Setting category="Next Medal" name="Hide medal if already shown in Next Medal"]
bool hideIfNext = true;

[Setting category="Next Medal" name="Show Delta in Next Medal"]
bool showDelta = true;


enum DeltaColor {
    Black = 0,
    Red = 1,
    RedYellowGreen = 2
}

[Setting category="Misc" name="Delta text color"]
DeltaColor deltaColor = DeltaColor::RedYellowGreen;

[Setting category="Misc" name="Relative Delta Color" description="Adapt color to medal time (instead of absolute values: yellow if delta < .5, green if <.1)"]
bool relativeDeltaColor = true;

[Setting category="Misc" name="Shadows"]
bool shadows = true;
