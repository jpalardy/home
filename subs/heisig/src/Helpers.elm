module Helpers exposing (..)


unique : List a -> List a
unique list =
    case list of
        [] ->
            []

        x :: rest ->
            x :: unique (List.filter ((/=) x) rest)
