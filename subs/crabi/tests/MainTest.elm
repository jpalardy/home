module MainTest exposing (suite)

import Expect
import Main
import Search
import Test exposing (..)


suite : Test
suite =
    let
        cardTreeTrunk =
            { kanji = "幹"
            , keywords = [ "kan", "miki", "tree trunk" ]
            , similar = False
            }

        cardTree =
            { kanji = "木"
            , keywords = [ "moku", "tree" ]
            , similar = False
            }

        cards =
            [ cardTree, cardTreeTrunk ]

        searchState =
            Search.new cards Main.searchKeywords Search.ShowNothing

        expectResult query list =
            searchState
                |> Main.search query
                |> .cards
                |> Expect.equal list
    in
    describe "Main"
        [ describe "search"
            [ test "finds one based on keywords" <|
                \_ ->
                    expectResult "trunk" [ cardTreeTrunk ]
            , test "finds one based on multiple keywords" <|
                \_ ->
                    expectResult "tree trunk" [ cardTreeTrunk ]
            , test "finds one based on multiple keywords (reversed)" <|
                \_ ->
                    expectResult "tree trunk" [ cardTreeTrunk ]
            , test "finds many based on keywords" <|
                \_ ->
                    expectResult "tree" [ cardTree, cardTreeTrunk ]
            , test "disregards whitespace in query" <|
                \_ ->
                    expectResult "    tree   " [ cardTree, cardTreeTrunk ]
            , test "finds many based on split query" <|
                \_ ->
                    expectResult "moku,kan" [ cardTree, cardTreeTrunk ]
            , test "finds many based on split query with whitespace" <|
                \_ ->
                    expectResult "   moku,kan   " [ cardTree, cardTreeTrunk ]
            , test "makes results unique" <|
                \_ ->
                    expectResult "tree,tree,tree" [ cardTree, cardTreeTrunk ]
            , test "doesn't match empty queries" <|
                \_ ->
                    expectResult "" []
            ]
        , describe "parseQuery"
            [ test "accepts one-word queries" <|
                \_ ->
                    Main.parseQuery "peach" |> Expect.equal [ [ "peach" ] ]
            , test "accepts one-word queries (with spaces)" <|
                \_ ->
                    Main.parseQuery "    peach    " |> Expect.equal [ [ "peach" ] ]
            , test "accepts multi-words queries" <|
                \_ ->
                    Main.parseQuery "    peach    tree    " |> Expect.equal [ [ "peach", "tree" ] ]
            , test "accepts multi-part queries" <|
                \_ ->
                    Main.parseQuery "    peach  ,  tree    " |> Expect.equal [ [ "peach" ], [ "tree" ] ]
            , test "accepts complicated queries" <|
                \_ ->
                    Main.parseQuery "  the ,   tall  peach  ,  tree    " |> Expect.equal [ [ "the" ], [ "tall", "peach" ], [ "tree" ] ]
            , test "accepts empty" <|
                \_ ->
                    Main.parseQuery "" |> Expect.equal []
            , test "accepts blank" <|
                \_ ->
                    Main.parseQuery "     " |> Expect.equal []
            , test "accepts multi-blank queries" <|
                \_ ->
                    Main.parseQuery "     " |> Expect.equal []
            , test "accepts multi-part blank queries" <|
                \_ ->
                    Main.parseQuery "  ,   ,   " |> Expect.equal []
            , test "extracts one kanji" <|
                \_ ->
                    Main.parseQuery "子" |> Expect.equal [ [ "子" ] ]
            , test "extracts all kanji" <|
                \_ ->
                    Main.parseQuery "子供" |> Expect.equal [ [ "子供" ], [ "子" ], [ "供" ] ]
            , test "extracts only kanji" <|
                \_ ->
                    Main.parseQuery "子供たち" |> Expect.equal [ [ "子供たち" ], [ "子" ], [ "供" ] ]
            , test "extracts kanji in combination queries" <|
                \_ ->
                    Main.parseQuery "   peach ,   tree  , 子供たち , さる   " |> Expect.equal [ [ "peach" ], [ "tree" ], [ "子供たち" ], [ "さる" ], [ "子" ], [ "供" ] ]
            ]
        ]
