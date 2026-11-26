let
    Tidy = (t as nullable text) as nullable text =>
        if t = null then null
        else
            let
                // non-breaking space (160) and narrow no-break space (8239) are left behind
                // by the encoding repair; Text.Trim does not recognise either as whitespace
                spaced   = Text.Replace(Text.Replace(t, Character.FromNumber(160), " "), Character.FromNumber(8239), " "),
                cleaned  = Text.Clean(Text.Trim(spaced)),
                // collapse any run of spaces to one: split, drop the empties, rejoin
                collapsed = Text.Combine(List.Select(Text.Split(cleaned, " "), (x) => x <> ""), " ")
            in
                collapsed
in
    Tidy
