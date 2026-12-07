[Setting category="Menu" name="Show Author"]
bool showAuthor = true;

[Setting category="Menu" name="Show Gold"]
bool showGold = false;

[Setting category="Menu" name="Show Silver"]
bool showSilver = false;

[Setting category="Menu" name="Show Bronze"]
bool showBronze = false;

[Setting category="Menu" name="Reverse medal order"]
bool reverseMedalOrder = false;

[Setting category="Menu" name="Hide medal if beaten"]
bool hideIfBeaten = true;

[Setting category="Menu" name="Dim medal if beaten" enableif="!hideIfBeaten"]
bool dimIfBeaten = false;


[Setting category="Next Medal" name="Show for Author medal"]
bool nextMedalForAuthor = true;

[Setting category="Next Medal" name="Show for Bronze medal when unplayed"]
bool nextMedalForBronzeUnplayed = false;

[Setting category="Next Medal" name="Show delta"]
bool showDelta = true;


enum DeltaColor {
    Black = 0,
    Red = 1,
    RedYellowGreen = 2
}

[Setting category="Misc" name="Delta text color"]
DeltaColor deltaColor = DeltaColor::RedYellowGreen;

[Setting category="Misc" name="Relative delta color" description="Adapt color to medal time (instead of absolute values: yellow if delta < .5, green if <.1)"]
bool relativeDeltaColor = true;

[Setting category="Misc" name="Shadows"]
bool shadows = true;
