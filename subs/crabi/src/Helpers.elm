module Helpers exposing (..)

import Html exposing (Html)


ifelse : Bool -> a -> a -> a
ifelse condition v1 v2 =
    if condition then
        v1

    else
        v2


renderIf : Bool -> Html msg -> Html msg
renderIf condition content =
    ifelse condition content (Html.text "")


unique : List a -> List a
unique list =
    case list of
        [] ->
            []

        x :: rest ->
            x :: unique (List.filter ((/=) x) rest)
