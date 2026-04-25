# Supabase Storage Upload Guide

## Step 1 — Rename your local files before uploading

The files in the `asl_signs/` folder have mixed case, spaces, and special characters.
Rename them exactly as shown below before uploading to Supabase Storage.

| Original filename         | Rename to          |
|---------------------------|--------------------|
| `Angry .mp4`              | `angry.mp4`        |
| `Apple.mp4`               | `apple.mp4`        |
| `Book.mp4`                | `book.mp4`         |
| `Bread.mp4`               | `bread.mp4`        |
| `Come.mp4`                | `come.mp4`         |
| `Cookie.mp4`              | `cookie.mp4`       |
| `Dad.mp4`                 | `dad.mp4`          |
| `Drink.mp4`               | `drink.mp4`        |
| `Eat.mp4`                 | `eat.mp4`          |
| `Friend.mp4`              | `friend.mp4`       |
| `Give.mp4`                | `give.mp4`         |
| `Go.mp4`                  | `go.mp4`           |
| `Goodbye (1).mp4`         | `goodbye.mp4`      |
| `Happy.mp4`               | `happy.mp4`        |
| `Hello.mp4`               | `hello.mp4`        |
| `Help.mp4`                | `help.mp4`         |
| `Home.mp4`                | `home.mp4`         |
| `I.mp4`                   | `i.mp4`            |
| `Love.mp4`                | `love.mp4`         |
| `Milk.mp4`                | `milk.mp4`         |
| `Mom.mp4`                 | `mom.mp4`          |
| `More.mp4`                | `more.mp4`         |
| `No.mp4`                  | `no.mp4`           |
| `Outside.mp4`             | `outside.mp4`      |
| `Play.mp4`                | `play.mp4`         |
| `Please.mp4`              | `please.mp4`       |
| `Sad (1).mp4`             | `sad.mp4`          |
| `Scared.mp4`              | `scared.mp4`       |
| `School.mp4`              | `school.mp4`       |
| `Sleep.mp4`               | `sleep.mp4`        |
| `Sorry.mp4`               | `sorry.mp4`        |
| `Stop.mp4`                | `stop.mp4`         |
| `Thank You.mp4`           | `thank_you.mp4`    |
| `Tired.mp4`               | `tired.mp4`        |
| `Want.mp4`                | `want.mp4`         |
| `Wash.mp4`                | `wash.mp4`         |
| `Water.mp4`               | `water.mp4`        |
| `Yes.mp4`                 | `yes.mp4`          |
| `You.mp4`                 | `you.mp4`          |

## Step 2 — Upload to Supabase Storage

1. Go to Supabase Dashboard → **Storage** → `asl-signs` bucket
2. Click **Upload files**
3. Select all 39 renamed `.mp4` files at once
4. Wait for all uploads to complete

## Step 3 — Run the SQL

1. Go to Supabase Dashboard → **SQL Editor** → **New query**
2. Open `supabase/schema.sql` from this project
3. Paste the entire contents and click **Run**

## Example sentences you can test

### Feelings
| What the child says                   | Signs played in order                    |
|---------------------------------------|------------------------------------------|
| "I am happy"                          | I → happy                                |
| "I am sad"                            | I → sad                                  |
| "I am angry"                          | I → angry                                |
| "I am scared"                         | I → scared                               |
| "I am tired"                          | I → tired                                |
| "I am sorry"                          | I → sorry                                |
| "I am scared please help"             | I → scared → please → help              |
| "I am tired please sleep"             | I → tired → please → sleep              |
| "I am sorry please help"             | I → sorry → please → help               |

### Food & Drink
| What the child says                   | Signs played in order                    |
|---------------------------------------|------------------------------------------|
| "I want to drink milk"                | I → want → drink → milk                 |
| "I want to drink water"               | I → want → drink → water                |
| "I want to eat"                       | I → want → eat                          |
| "I want to eat an apple"              | I → want → eat → apple                  |
| "I want to eat a cookie"              | I → want → eat → cookie                 |
| "I want to eat bread"                 | I → want → eat → bread                  |
| "I want more milk"                    | I → want → more → milk                  |
| "I want more water"                   | I → want → more → water                 |
| "I want more bread"                   | I → want → more → bread                 |
| "I want more cookie please"           | I → want → more → cookie → please       |
| "I want to drink more milk"           | I → want → drink → more → milk          |
| "I want to eat more"                  | I → want → eat → more                   |
| "Give me water please"                | give → water → please                   |
| "Give me more milk please"            | give → more → milk → please             |
| "Give me bread please"                | give → bread → please                   |
| "Please give me water"                | please → give → water                   |
| "I want bread and water"              | I → want → bread → water                |
| "No more please"                      | no → more → please                      |
| "I want to eat a cookie please"       | I → want → eat → cookie → please        |

### Going Places & Actions
| What the child says                   | Signs played in order                    |
|---------------------------------------|------------------------------------------|
| "I want to go outside"                | I → want → go → outside                 |
| "I want to go home"                   | I → want → go → home                    |
| "I want to go to school"              | I → want → go → school                  |
| "I want to play"                      | I → want → play                         |
| "I want to play outside"              | I → want → play → outside               |
| "I want to play outside please"       | I → want → play → outside → please      |
| "I want to go outside and play"       | I → want → go → outside → play          |
| "I want to sleep"                     | I → want → sleep                        |
| "I want to sleep please"              | I → want → sleep → please               |
| "I want to wash"                      | I → want → wash                         |
| "I want to wash please"               | I → want → wash → please                |
| "I want to go home please"            | I → want → go → home → please           |
| "Go outside please"                   | go → outside → please                   |
| "Come outside please"                 | come → outside → please                 |
| "Come home please"                    | come → home → please                    |
| "Come please"                         | come → please                           |

### People & Love
| What the child says                   | Signs played in order                    |
|---------------------------------------|------------------------------------------|
| "I love mom"                          | I → love → mom                          |
| "I love dad"                          | I → love → dad                          |
| "I love you"                          | I → love → you                          |
| "I love you mom"                      | I → love → you → mom                    |
| "I love you dad"                      | I → love → you → dad                    |
| "I love mom and dad"                  | I → love → mom → dad                    |
| "Mom I love you"                      | mom → I → love → you                    |
| "I want mom"                          | I → want → mom                          |
| "I want dad"                          | I → want → dad                          |
| "Hello mom"                           | hello → mom                             |
| "Hello dad"                           | hello → dad                             |
| "Hello friend"                        | hello → friend                          |
| "Come mom"                            | come → mom                              |
| "Come dad"                            | come → dad                              |
| "Dad help please"                     | dad → help → please                     |
| "Mom help me please"                  | mom → help → please                     |
| "Goodbye mom"                         | goodbye → mom                           |
| "Goodbye dad"                         | goodbye → dad                           |
| "Goodbye mom I love you"              | goodbye → mom → I → love → you          |

### Requests & Basics
| What the child says                   | Signs played in order                    |
|---------------------------------------|------------------------------------------|
| "Please help"                         | please → help                           |
| "Help please"                         | help → please                           |
| "Stop please"                         | stop → please                           |
| "More please"                         | more → please                           |
| "Yes please"                          | yes → please                            |
| "Give me more please"                 | give → more → please                    |
| "No stop please"                      | no → stop → please                      |
| "Please come"                         | please → come                           |
| "Please stop"                         | please → stop                           |
| "No I want water"                     | no → I → want → water                   |
| "Yes I want more"                     | yes → I → want → more                   |
| "Yes I want to go outside"            | yes → I → want → go → outside           |
| "No I want to go home"                | no → I → want → go → home               |

### Greetings
| What the child says                   | Signs played in order                    |
|---------------------------------------|------------------------------------------|
| "Hello"                               | hello                                   |
| "Goodbye"                             | goodbye                                 |
| "Thank you"                           | thank_you                               |
| "Thanks"                              | thank_you                               |
| "Hello I want water"                  | hello → I → want → water                |

### Books & School
| What the child says                   | Signs played in order                    |
|---------------------------------------|------------------------------------------|
| "I want a book"                       | I → want → book                         |
| "I want to read a book"               | I → want → book                         |
| "I want a book please"                | I → want → book → please                |
| "I want to go to school"              | I → want → go → school                  |
| "I love school"                       | I → love → school                       |
| "School please"                       | school → please                         |

### Longer / Mixed Sentences
| What the child says                        | Signs played in order                     |
|--------------------------------------------|-------------------------------------------|
| "I want to drink water please"             | I → want → drink → water → please        |
| "I want to eat a cookie and drink milk"    | I → want → eat → cookie → drink → milk   |
| "I want to go outside and play please"     | I → want → go → outside → play → please  |
| "I love playing outside"                   | I → love → play → outside                |
| "I love home"                              | I → love → home                          |
| "I want to go home and sleep"              | I → want → go → home → sleep             |
| "Please give me more water"                | please → give → more → water             |
| "I am happy please play"                   | I → happy → please → play                |
| "I am scared please come"                  | I → scared → please → come               |
| "I am sad please help"                     | I → sad → please → help                  |
