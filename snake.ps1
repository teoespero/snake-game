<#
    Snake.ps1
    PowerShell Console Snake Game

    Name: Teo Espero

    Description:
    A simple Snake game that runs inside the PowerShell console.

    Features:
    - Bigger play area
    - Centered start splash screen
    - Animated splash screen
    - Centered game board
    - Centered score
    - Animated game-over splash screen
    - Option to play again or exit

    Controls:
    Arrow Keys or WASD = Move
    Q = Quit

    Revision History:
    Version 1.0 - Initial version
        - Created basic PowerShell Snake game.
        - Added snake movement, food, score, wall collision, and self-collision.

    Version 1.1 - Source code documentation
        - Added comments explaining the major sections of the script.
        - Added function descriptions for easier reading and maintenance.

    Version 1.2 - Splash screen and centered layout
        - Added a centered start splash screen.
        - Centered the game board on the console window.
        - Centered the score display and game-over message.

    Version 1.3 - Replay option
        - Added a game-over splash screen.
        - Added option to play again or exit after the game ends.

    Version 1.4 - Bigger play area
        - Increased the play area to 70 columns by 25 rows.
        - Adjusted the starting snake position to begin near the center.
        - Updated the required console window size check.

    Version 1.5 - Parser fix
        - Removed commas from splash screen arrays to avoid parser errors.

    Version 1.6 - Animated splash screens
        - Added animated text display for the start splash screen.
        - Added a small moving snake animation before the game starts.
        - Added animated game-over screen with blinking replay/exit prompt.
#>

$ErrorActionPreference = "Stop"

# ------------------------------------------------------------
# Game Settings
# ------------------------------------------------------------

$Width = 70
$Height = 25

# Lower number = faster snake
$DelayMs = 75

# ------------------------------------------------------------
# Centering Helper Functions
# ------------------------------------------------------------

function Get-CenteredX {
    param(
        [int]$ContentWidth
    )

    return [Math]::Max(0, [int][Math]::Floor(([Console]::WindowWidth - $ContentWidth) / 2))
}

function Get-CenteredY {
    param(
        [int]$ContentHeight
    )

    return [Math]::Max(0, [int][Math]::Floor(([Console]::WindowHeight - $ContentHeight) / 2))
}

function Write-CenteredText {
    param(
        [string]$Text,
        [int]$Y
    )

    $x = Get-CenteredX -ContentWidth $Text.Length

    [Console]::SetCursorPosition($x, $Y)
    Write-Host $Text -NoNewline
}

function Write-CenteredAnimatedText {
    param(
        [string]$Text,
        [int]$Y,
        [int]$DelayMs = 25
    )

    $x = Get-CenteredX -ContentWidth $Text.Length
    [Console]::SetCursorPosition($x, $Y)

    foreach ($char in $Text.ToCharArray()) {
        Write-Host $char -NoNewline
        Start-Sleep -Milliseconds $DelayMs
    }
}

function Clear-Line {
    param(
        [int]$Y
    )

    [Console]::SetCursorPosition(0, $Y)
    Write-Host (" " * ([Console]::WindowWidth - 1)) -NoNewline
}

function New-BoxLine {
    param(
        [string]$Text,
        [int]$InnerWidth = 42
    )

    if ($Text.Length -gt $InnerWidth) {
        $Text = $Text.Substring(0, $InnerWidth)
    }

    $leftPadding = [int][Math]::Floor(($InnerWidth - $Text.Length) / 2)
    $rightPadding = $InnerWidth - $Text.Length - $leftPadding

    return "#" + (" " * $leftPadding) + $Text + (" " * $rightPadding) + "#"
}

# ------------------------------------------------------------
# Start Splash Screen
# ------------------------------------------------------------

function Show-StartSplashScreen {

    Clear-Host

    $splashLines = @(
        "############################################"
        New-BoxLine -Text ""
        New-BoxLine -Text "POWERSHELL SNAKE"
        New-BoxLine -Text ""
        New-BoxLine -Text "Teo Espero"
        New-BoxLine -Text ""
        "############################################"
        ""
        "Eat the food (*) and avoid the walls."
        "Use Arrow Keys or WASD to move."
        "Press Q anytime to quit."
    )

    $startY = Get-CenteredY -ContentHeight ($splashLines.Count + 5)

    for ($i = 0; $i -lt $splashLines.Count; $i++) {
        Write-CenteredAnimatedText -Text $splashLines[$i] -Y ($startY + $i) -DelayMs 10
    }

    # Small animated snake under the splash screen.
    $snakeY = $startY + $splashLines.Count + 2
    $animationWidth = 30
    $snakeText = "oOo"

    for ($i = 0; $i -lt $animationWidth; $i++) {
        $x = Get-CenteredX -ContentWidth ($animationWidth + $snakeText.Length)

        [Console]::SetCursorPosition($x + $i, $snakeY)
        Write-Host $snakeText -NoNewline

        Start-Sleep -Milliseconds 50

        [Console]::SetCursorPosition($x + $i, $snakeY)
        Write-Host (" " * $snakeText.Length) -NoNewline
    }

    Write-CenteredText -Text "Press any key to start..." -Y ($snakeY + 2)

    [void][Console]::ReadKey($true)
}

# ------------------------------------------------------------
# Game Over Splash Screen
# ------------------------------------------------------------

function Show-GameOverSplashScreen {
    param(
        [int]$Score
    )

    Clear-Host

    $gameOverLines = @(
        "############################################"
        New-BoxLine -Text ""
        New-BoxLine -Text "GAME OVER"
        New-BoxLine -Text ""
        New-BoxLine -Text "Final Score: $Score"
        New-BoxLine -Text ""
        "############################################"
        ""
        "Press P to play again."
        "Press E or Q to exit."
    )

    $startY = Get-CenteredY -ContentHeight ($gameOverLines.Count + 3)

    for ($i = 0; $i -lt $gameOverLines.Count; $i++) {
        Write-CenteredAnimatedText -Text $gameOverLines[$i] -Y ($startY + $i) -DelayMs 12
    }

    $promptY = $startY + $gameOverLines.Count + 2
    $promptText = "Choose: P = Play Again | E/Q = Exit"

    while ($true) {
        Write-CenteredText -Text $promptText -Y $promptY
        Start-Sleep -Milliseconds 500

        Clear-Line -Y $promptY
        Start-Sleep -Milliseconds 250

        if ([Console]::KeyAvailable) {
            $key = [Console]::ReadKey($true).Key

            switch ($key) {
                "P" {
                    return "PlayAgain"
                }

                "E" {
                    return "Exit"
                }

                "Q" {
                    return "Exit"
                }
            }
        }
    }
}

# ------------------------------------------------------------
# Function: New-Point
# ------------------------------------------------------------

function New-Point {
    param(
        [int]$X,
        [int]$Y
    )

    [PSCustomObject]@{
        X = $X
        Y = $Y
    }
}

# ------------------------------------------------------------
# Function: Get-PointKey
# ------------------------------------------------------------

function Get-PointKey {
    param(
        [int]$X,
        [int]$Y
    )

    return "$X,$Y"
}

# ------------------------------------------------------------
# Function: Test-SnakeContains
# ------------------------------------------------------------

function Test-SnakeContains {
    param(
        [object[]]$Snake,
        [int]$X,
        [int]$Y
    )

    $key = Get-PointKey -X $X -Y $Y

    foreach ($part in $Snake) {
        $partKey = Get-PointKey -X $part.X -Y $part.Y

        if ($partKey -eq $key) {
            return $true
        }
    }

    return $false
}

# ------------------------------------------------------------
# Function: New-Food
# ------------------------------------------------------------

function New-Food {
    param(
        [object[]]$Snake,
        [int]$Width,
        [int]$Height
    )

    do {
        $x = Get-Random -Minimum 1 -Maximum ($Width + 1)
        $y = Get-Random -Minimum 1 -Maximum ($Height + 1)
    } while (Test-SnakeContains -Snake $Snake -X $x -Y $y)

    return New-Point -X $x -Y $y
}

# ------------------------------------------------------------
# Function: Set-GameLayout
# ------------------------------------------------------------

function Set-GameLayout {
    $boardWidth = $Width + 2
    $boardHeight = $Height + 6

    $script:GameOffsetX = Get-CenteredX -ContentWidth $boardWidth
    $script:GameOffsetY = Get-CenteredY -ContentHeight $boardHeight
}

# ------------------------------------------------------------
# Function: Draw-Point
# ------------------------------------------------------------

function Draw-Point {
    param(
        [int]$X,
        [int]$Y,
        [string]$Char
    )

    [Console]::SetCursorPosition($script:GameOffsetX + $X, $script:GameOffsetY + $Y)
    Write-Host $Char -NoNewline
}

# ------------------------------------------------------------
# Function: Draw-Border
# ------------------------------------------------------------

function Draw-Border {
    param(
        [int]$Width,
        [int]$Height
    )

    [Console]::SetCursorPosition($script:GameOffsetX, $script:GameOffsetY)
    Write-Host ("#" * ($Width + 2)) -NoNewline

    for ($y = 1; $y -le $Height; $y++) {
        [Console]::SetCursorPosition($script:GameOffsetX, $script:GameOffsetY + $y)
        Write-Host "#" -NoNewline

        [Console]::SetCursorPosition($script:GameOffsetX + $Width + 1, $script:GameOffsetY + $y)
        Write-Host "#" -NoNewline
    }

    [Console]::SetCursorPosition($script:GameOffsetX, $script:GameOffsetY + $Height + 1)
    Write-Host ("#" * ($Width + 2)) -NoNewline
}

# ------------------------------------------------------------
# Function: Draw-Score
# ------------------------------------------------------------

function Draw-Score {
    param(
        [int]$Score
    )

    $scoreText = "Score: $Score | Move: Arrow Keys/WASD | Quit: Q"
    $scoreY = $script:GameOffsetY + $Height + 3

    Clear-Line -Y $scoreY
    Write-CenteredText -Text $scoreText -Y $scoreY
}

# ------------------------------------------------------------
# Function: Start-SnakeGame
# ------------------------------------------------------------

function Start-SnakeGame {

    Clear-Host
    Set-GameLayout

    $score = 0
    $gameOver = $false

    $startX = [int][Math]::Floor($Width / 2)
    $startY = [int][Math]::Floor($Height / 2)

    $snake = @(
        New-Point -X $startX -Y $startY
        New-Point -X ($startX - 1) -Y $startY
        New-Point -X ($startX - 2) -Y $startY
    )

    $direction = "Right"
    $nextDirection = "Right"

    $food = New-Food -Snake $snake -Width $Width -Height $Height

    Draw-Border -Width $Width -Height $Height
    Draw-Score -Score $score

    Draw-Point -X $food.X -Y $food.Y -Char "*"

    for ($i = 0; $i -lt $snake.Count; $i++) {
        if ($i -eq 0) {
            Draw-Point -X $snake[$i].X -Y $snake[$i].Y -Char "O"
        }
        else {
            Draw-Point -X $snake[$i].X -Y $snake[$i].Y -Char "o"
        }
    }

    while (-not $gameOver) {

        while ([Console]::KeyAvailable) {
            $key = [Console]::ReadKey($true).Key

            switch ($key) {
                "UpArrow" {
                    if ($nextDirection -ne "Down") {
                        $nextDirection = "Up"
                    }
                }

                "W" {
                    if ($nextDirection -ne "Down") {
                        $nextDirection = "Up"
                    }
                }

                "DownArrow" {
                    if ($nextDirection -ne "Up") {
                        $nextDirection = "Down"
                    }
                }

                "S" {
                    if ($nextDirection -ne "Up") {
                        $nextDirection = "Down"
                    }
                }

                "LeftArrow" {
                    if ($nextDirection -ne "Right") {
                        $nextDirection = "Left"
                    }
                }

                "A" {
                    if ($nextDirection -ne "Right") {
                        $nextDirection = "Left"
                    }
                }

                "RightArrow" {
                    if ($nextDirection -ne "Left") {
                        $nextDirection = "Right"
                    }
                }

                "D" {
                    if ($nextDirection -ne "Left") {
                        $nextDirection = "Right"
                    }
                }

                "Q" {
                    $gameOver = $true
                }
            }
        }

        if ($gameOver) {
            break
        }

        $direction = $nextDirection

        $head = $snake[0]

        $newX = $head.X
        $newY = $head.Y

        switch ($direction) {
            "Up" {
                $newY--
            }

            "Down" {
                $newY++
            }

            "Left" {
                $newX--
            }

            "Right" {
                $newX++
            }
        }

        # Wall collision
        if ($newX -lt 1 -or $newX -gt $Width -or $newY -lt 1 -or $newY -gt $Height) {
            $gameOver = $true
            break
        }

        $willEat = ($newX -eq $food.X -and $newY -eq $food.Y)

        # Self-collision check
        $bodyToCheck = @()

        if ($willEat) {
            $lastIndex = $snake.Count - 1
        }
        else {
            $lastIndex = $snake.Count - 2
        }

        for ($i = 0; $i -le $lastIndex; $i++) {
            if ($i -ge 0) {
                $bodyToCheck += $snake[$i]
            }
        }

        if (Test-SnakeContains -Snake $bodyToCheck -X $newX -Y $newY) {
            $gameOver = $true
            break
        }

        $newHead = New-Point -X $newX -Y $newY
        $oldTail = $snake[$snake.Count - 1]

        $snake = @($newHead) + $snake

        Draw-Point -X $snake[1].X -Y $snake[1].Y -Char "o"

        if ($willEat) {
            $score += 10

            $food = New-Food -Snake $snake -Width $Width -Height $Height

            Draw-Point -X $food.X -Y $food.Y -Char "*"
            Draw-Score -Score $score
        }
        else {
            $snake = $snake[0..($snake.Count - 2)]
            Draw-Point -X $oldTail.X -Y $oldTail.Y -Char " "
        }

        Draw-Point -X $newHead.X -Y $newHead.Y -Char "O"

        Start-Sleep -Milliseconds $DelayMs
    }

    return $score
}

# ------------------------------------------------------------
# Main Program
# ------------------------------------------------------------

try {
    [Console]::CursorVisible = $false

    $requiredWidth = $Width + 10
    $requiredHeight = $Height + 8

    if ([Console]::WindowWidth -lt $requiredWidth -or [Console]::WindowHeight -lt $requiredHeight) {
        Clear-Host
        Write-Host "Please make your PowerShell window bigger and run the game again."
        Write-Host "Recommended minimum size: $requiredWidth columns by $requiredHeight rows."
        return
    }

    Show-StartSplashScreen

    $keepPlaying = $true

    while ($keepPlaying) {
        $finalScore = Start-SnakeGame
        $choice = Show-GameOverSplashScreen -Score $finalScore

        if ($choice -eq "Exit") {
            $keepPlaying = $false
        }
    }

    Clear-Host
    Write-CenteredText -Text "Thanks for playing PowerShell Snake!" -Y (Get-CenteredY -ContentHeight 1)
    Start-Sleep -Seconds 2
    Clear-Host
}
finally {
    [Console]::CursorVisible = $true
}