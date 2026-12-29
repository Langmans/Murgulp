# The guild's scores

Every client has the code and the saved scores in its own hands, and there is no server of ours. So a
score is not believed: whoever gets one plays the game over.

## A game as text

The game goes in steps of 1/60 second, whatever the frame rate. Its only chance, where fleeing
adventurers go, comes from numbers made in the game itself, by a
[Lehmer generator](https://en.wikipedia.org/wiki/Lehmer_random_number_generator). So the same start and the same turns play the
same game again, in every client. That is all a recorded game is (`Game/Replay.lua`):

```
difficulty,salt,steps,turns
```

A turn is the time since the turn before it and a direction, in two letters mostly. A game of two minutes is
some 500 letters.

The chance begins at a number made of the salt and **the player's name**. The name of who sends a score
comes from the game server
([CHAT_MSG_ADDON](https://warcraft.wiki.gg/wiki/CHAT_MSG_ADDON)). A copied game therefore plays differently under the name of who copied it, and
does not count.

## Over the wire

On the guild's addon channel, with [AceComm](https://www.wowace.com/projects/ace3/pages/api/ace-comm-3-0) (`Core/Guild.lua`):

| Message | |
|---|---|
| `H:rules:easy:normal:hard:nospells` | hello: my best scores, please say yours |
| `O:rules:easy:normal:hard:nospells` | my best scores, after a new one or to answer a hello |
| `G:rules:name:difficulty` | let me have that game of yours |
| `R:rules:score:game` | the game |

A new difficulty goes last, as an older version counts the scores and skips those it does not know.

A client asks only for a score higher than the one it has. It plays the game over 200 steps a frame, not in
a fight, and keeps the score when it comes out the same. It does not ask again for one that did not.

Scores are kept per guild, so those of who is offline are there too. The own ones are per character, as a
game belongs to a name.

## When the rules change

`Replay.RULES` goes up with every change that makes a recorded game play differently. Scores by other
rules are not compared and not shown. `tests/replay_spec.lua` plays a recorded game over and turns red when
such a change was missed; `tools/golden.lua` records a new one.

## What stays possible

- A bot: that is a real game.
- Playing slowed down: the turns do not show it.
- Copying a game in which nobody ever fled, as chance had no say in it. Those are low scores.
