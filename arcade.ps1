
# ============================================
# PowerShell Arcade v0.1
# Windows Forms Edition
# PowerShell 5.1+
# ============================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

[System.Windows.Forms.Application]::EnableVisualStyles()

# --------------------------------------------
# Common game window
# --------------------------------------------

function Show-ArcadeGame {
    param([string]$Game)

    $form = New-Object System.Windows.Forms.Form
    $form.Text = "PowerShell Arcade - $Game"
    $form.Size = New-Object System.Drawing.Size(640, 520)
    $form.StartPosition = "CenterScreen"
    $form.BackColor = [System.Drawing.Color]::FromArgb(18, 24, 38)
    $form.ForeColor = [System.Drawing.Color]::White
    $form.KeyPreview = $true
    $form.FormBorderStyle = "FixedSingle"
    $form.MaximizeBox = $false

    $panel = New-Object System.Windows.Forms.Panel
    $panel.Location = New-Object System.Drawing.Point(10, 10)
    $panel.Size = New-Object System.Drawing.Size(600, 420)
    $panel.BackColor = [System.Drawing.Color]::FromArgb(9, 14, 25)
    $form.Controls.Add($panel)

    $status = New-Object System.Windows.Forms.Label
    $status.Location = New-Object System.Drawing.Point(10, 438)
    $status.Size = New-Object System.Drawing.Size(600, 25)
    $status.ForeColor = [System.Drawing.Color]::Cyan
    $status.TextAlign = "MiddleCenter"
    $status.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $form.Controls.Add($status)

    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = 100

    $state = @{}

    # ----------------------------------------
    # SNAKE
    # ----------------------------------------

    if ($Game -eq "Snake") {

        $timer.Interval = 120

        $state.Body = [System.Collections.ArrayList]::new()
        [void]$state.Body.Add([System.Drawing.Point]::new(10, 10))
        [void]$state.Body.Add([System.Drawing.Point]::new(9, 10))
        [void]$state.Body.Add([System.Drawing.Point]::new(8, 10))

        $state.Direction = "Right"
        $state.Food = [System.Drawing.Point]::new(18, 10)
        $state.Score = 0
        $state.Over = $false

        $panel.Add_Paint({
            param($sender, $e)

            $g = $e.Graphics
            $g.Clear([System.Drawing.Color]::FromArgb(9, 14, 25))

            foreach ($p in $state.Body) {
                $g.FillRectangle(
                    [System.Drawing.Brushes]::LimeGreen,
                    $p.X * 20, $p.Y * 20, 18, 18
                )
            }

            $g.FillEllipse(
                [System.Drawing.Brushes]::Red,
                $state.Food.X * 20,
                $state.Food.Y * 20, 18, 18
            )

            $g.DrawString(
                "Score: $($state.Score)",
                [System.Drawing.SystemFonts]::DefaultFont,
                [System.Drawing.Brushes]::White, 5, 5
            )

            if ($state.Over) {
                $g.DrawString(
                    "GAME OVER - Press R to restart",
                    [System.Drawing.Font]::new("Arial", 18),
                    [System.Drawing.Brushes]::Yellow, 125, 190
                )
            }
        })

        $timer.Add_Tick({
            if ($state.Over) { return }

            $head = $state.Body[0]
            $x = $head.X
            $y = $head.Y

            switch ($state.Direction) {
                "Up"    { $y-- }
                "Down"  { $y++ }
                "Left"  { $x-- }
                "Right" { $x++ }
            }

            $next = [System.Drawing.Point]::new($x, $y)

            if ($x -lt 0 -or $x -ge 30 -or
                $y -lt 0 -or $y -ge 21 -or
                $state.Body.Contains($next)) {

                $state.Over = $true
                $timer.Stop()
                $panel.Invalidate()
                return
            }

            [void]$state.Body.Insert(0, $next)

            if ($next -eq $state.Food) {
                $state.Score += 10

                do {
                    $fx = Get-Random -Minimum 0 -Maximum 30
                    $fy = Get-Random -Minimum 0 -Maximum 21
                    $food = [System.Drawing.Point]::new($fx, $fy)
                } while ($state.Body.Contains($food))

                $state.Food = $food
            }
            else {
                $state.Body.RemoveAt($state.Body.Count - 1)
            }

            $status.Text = "Snake | Score: $($state.Score)"
            $panel.Invalidate()
        })

        $form.Add_KeyDown({
            param($sender, $e)

            if ($e.KeyCode -eq "Up" -and $state.Direction -ne "Down") {
                $state.Direction = "Up"
            }
            elseif ($e.KeyCode -eq "Down" -and $state.Direction -ne "Up") {
                $state.Direction = "Down"
            }
            elseif ($e.KeyCode -eq "Left" -and $state.Direction -ne "Right") {
                $state.Direction = "Left"
            }
            elseif ($e.KeyCode -eq "Right" -and $state.Direction -ne "Left") {
                $state.Direction = "Right"
            }
        })
    }

    # ----------------------------------------
    # SPACE SHOOTER
    # ----------------------------------------

    elseif ($Game -eq "Space Shooter") {

        $state.PlayerX = 300
        $state.Bullets = [System.Collections.ArrayList]::new()
        $state.Enemies = [System.Collections.ArrayList]::new()
        $state.Score = 0
        $state.Over = $false
        $state.Tick = 0
        $state.Cooldown = 0

        $panel.Add_Paint({
            param($sender, $e)

            $g = $e.Graphics
            $g.Clear([System.Drawing.Color]::FromArgb(5, 8, 22))

            # Player spaceship
            $points = [System.Drawing.Point[]]@(
                [System.Drawing.Point]::new($state.PlayerX, 365),
                [System.Drawing.Point]::new(($state.PlayerX - 18), 400),
                [System.Drawing.Point]::new(($state.PlayerX + 18), 400)
            )

            $g.FillPolygon([System.Drawing.Brushes]::Cyan, $points)

            foreach ($b in $state.Bullets) {
                $g.FillRectangle(
                    [System.Drawing.Brushes]::Yellow,
                    $b.X, $b.Y, 5, 12
                )
            }

            foreach ($enemy in $state.Enemies) {
                $g.FillEllipse(
                    [System.Drawing.Brushes]::Red,
                    $enemy.X - 12, $enemy.Y - 12, 24, 24
                )
            }

            $g.DrawString(
                "Score: $($state.Score)",
                [System.Drawing.SystemFonts]::DefaultFont,
                [System.Drawing.Brushes]::White, 5, 5
            )

            if ($state.Over) {
                $g.DrawString(
                    "GAME OVER - Press R to restart",
                    [System.Drawing.Font]::new("Arial", 18),
                    [System.Drawing.Brushes]::Yellow, 125, 190
                )
            }
        })

        $timer.Add_Tick({
            if ($state.Over) { return }

            $state.Tick++
            $state.Cooldown--

            if ($state.Tick % 15 -eq 0) {
                $enemy = @{
                    X = Get-Random -Minimum 20 -Maximum 580
                    Y = 0
                }
                [void]$state.Enemies.Add($enemy)
            }

            for ($i = $state.Bullets.Count - 1; $i -ge 0; $i--) {
                $b = $state.Bullets[$i]
                $b.Y -= 12

                if ($b.Y -lt 0) {
                    $state.Bullets.RemoveAt($i)
                }
            }

            for ($i = $state.Enemies.Count - 1; $i -ge 0; $i--) {
                $enemy = $state.Enemies[$i]
                $enemy.Y += 4

                if ($enemy.Y -ge 350 -and
                    [Math]::Abs($enemy.X - $state.PlayerX) -lt 25) {
                    $state.Over = $true
                    $timer.Stop()
                    break
                }

                if ($enemy.Y -gt 420) {
                    $state.Over = $true
                    $timer.Stop()
                    break
                }

                for ($j = $state.Bullets.Count - 1; $j -ge 0; $j--) {
                    $b = $state.Bullets[$j]

                    if ([Math]::Abs($b.X - $enemy.X) -lt 15 -and
                        [Math]::Abs($b.Y - $enemy.Y) -lt 15) {

                        $state.Score += 10
                        $state.Enemies.RemoveAt($i)
                        $state.Bullets.RemoveAt($j)
                        break
                    }
                }
            }

            $status.Text = "Space Shooter | Score: $($state.Score)"
            $panel.Invalidate()
        })

        $form.Add_KeyDown({
            param($sender, $e)

            if ($e.KeyCode -eq "Left") {
                $state.PlayerX = [Math]::Max(20, $state.PlayerX - 20)
            }
            elseif ($e.KeyCode -eq "Right") {
                $state.PlayerX = [Math]::Min(580, $state.PlayerX + 20)
            }
            elseif ($e.KeyCode -eq "Space" -and
                    $state.Cooldown -le 0 -and -not $state.Over) {

                [void]$state.Bullets.Add(@{
                    X = $state.PlayerX
                    Y = 365
                })
                $state.Cooldown = 5
            }
        })
    }

    # ----------------------------------------
    # BREAKOUT
    # ----------------------------------------

    elseif ($Game -eq "Breakout") {

        $state.BallX = 300
        $state.BallY = 300
        $state.DX = 4
        $state.DY = -4
        $state.PaddleX = 250
        $state.Score = 0
        $state.Lives = 3
        $state.Over = $false
        $state.Bricks = [System.Collections.ArrayList]::new()

        for ($row = 0; $row -lt 5; $row++) {
            for ($col = 0; $col -lt 10; $col++) {
                [void]$state.Bricks.Add(@{
                    X = 10 + ($col * 58)
                    Y = 30 + ($row * 27)
                    W = 52
                    H = 20
                })
            }
        }

        $panel.Add_Paint({
            param($sender, $e)

            $g = $e.Graphics
            $g.Clear([System.Drawing.Color]::FromArgb(9, 14, 25))

            foreach ($brick in $state.Bricks) {
                $g.FillRectangle(
                    [System.Drawing.Brushes]::DeepSkyBlue,
                    $brick.X, $brick.Y, $brick.W, $brick.H
                )
            }

            $g.FillRectangle(
                [System.Drawing.Brushes]::White,
                $state.PaddleX, 390, 100, 12
            )

            $g.FillEllipse(
                [System.Drawing.Brushes]::Yellow,
                $state.BallX - 7, $state.BallY - 7, 14, 14
            )

            $g.DrawString(
                "Score: $($state.Score)  Lives: $($state.Lives)",
                [System.Drawing.SystemFonts]::DefaultFont,
                [System.Drawing.Brushes]::White, 5, 5
            )

            if ($state.Over) {
                $message = "GAME OVER"
                if ($state.Bricks.Count -eq 0) {
                    $message = "YOU WIN!"
                }

                $g.DrawString(
                    "$message - Press R to restart",
                    [System.Drawing.Font]::new("Arial", 17),
                    [System.Drawing.Brushes]::Yellow, 115, 190
                )
            }
        })

        $timer.Add_Tick({
            if ($state.Over) { return }

            $state.BallX += $state.DX
            $state.BallY += $state.DY

            if ($state.BallX -le 7 -or $state.BallX -ge 593) {
                $state.DX = -$state.DX
            }

            if ($state.BallY -le 7) {
                $state.DY = [Math]::Abs($state.DY)
            }

            # Paddle collision
            if ($state.BallY -ge 380 -and
                $state.BallY -le 402 -and
                $state.BallX -ge $state.PaddleX -and
                $state.BallX -le ($state.PaddleX + 100)) {

                $state.DY = -[Math]::Abs($state.DY)
            }

            # Ball lost
            if ($state.BallY -gt 420) {
                $state.Lives--

                if ($state.Lives -le 0) {
                    $state.Over = $true
                    $timer.Stop()
                }
                else {
                    $state.BallX = 300
                    $state.BallY = 300
                    $state.DY = -4
                }
            }

            # Brick collision
            for ($i = $state.Bricks.Count - 1; $i -ge 0; $i--) {
                $brick = $state.Bricks[$i]

                if ($state.BallX -ge $brick.X -and
                    $state.BallX -le ($brick.X + $brick.W) -and
                    $state.BallY -ge $brick.Y -and
                    $state.BallY -le ($brick.Y + $brick.H)) {

                    $state.Bricks.RemoveAt($i)
                    $state.DY = -$state.DY
                    $state.Score += 10
                    break
                }
            }

            if ($state.Bricks.Count -eq 0) {
                $state.Over = $true
                $timer.Stop()
            }

            $status.Text = "Breakout | Score: $($state.Score) | Lives: $($state.Lives)"
            $panel.Invalidate()
        })

        $form.Add_KeyDown({
            param($sender, $e)

            if ($e.KeyCode -eq "Left") {
                $state.PaddleX = [Math]::Max(0, $state.PaddleX - 25)
            }
            elseif ($e.KeyCode -eq "Right") {
                $state.PaddleX = [Math]::Min(500, $state.PaddleX + 25)
            }
        })
    }

    # ----------------------------------------
    # TIC-TAC-TOE
    # ----------------------------------------

    elseif ($Game -eq "Tic-Tac-Toe") {

        $panel.Visible = $false
        $panel.Enabled = $false

        $state.Board = @("", "", "", "", "", "", "", "", "")
        $state.Turn = "X"
        $state.Finished = $false

        $status.Text = "Player X's turn"

        $buttons = @()

        for ($i = 0; $i -lt 9; $i++) {
            $button = New-Object System.Windows.Forms.Button
            $button.Size = New-Object System.Drawing.Size(115, 105)
            $button.Location = New-Object System.Drawing.Point(
                (85 + (($i % 3) * 120)),
                (20 + ([Math]::Floor($i / 3) * 110))
            )
            $button.Font = New-Object System.Drawing.Font("Arial", 30)
            $button.BackColor = [System.Drawing.Color]::FromArgb(35, 48, 70)
            $button.ForeColor = [System.Drawing.Color]::White
            $button.FlatStyle = "Flat"
            $button.Tag = $i

            $form.Controls.Add($button)
            $buttons += $button

            $button.Add_Click({
                param($sender, $e)

                $index = [int]$sender.Tag

                if ($state.Finished -or $state.Board[$index] -ne "") {
                    return
                }

                $state.Board[$index] = $state.Turn
                $sender.Text = $state.Turn

                $wins = @(
                    @(0,1,2), @(3,4,5), @(6,7,8),
                    @(0,3,6), @(1,4,7), @(2,5,8),
                    @(0,4,8), @(2,4,6)
                )

                foreach ($line in $wins) {
                    if ($state.Board[$line[0]] -ne "" -and
                        $state.Board[$line[0]] -eq $state.Board[$line[1]] -and
                        $state.Board[$line[1]] -eq $state.Board[$line[2]]) {

                        $state.Finished = $true
                        $status.Text = "Player $($state.Turn) WINS!"
                        return
                    }
                }

                if (@($state.Board | Where-Object { $_ -eq "" }).Count -eq 0) {
                    $state.Finished = $true
                    $status.Text = "DRAW!"
                    return
                }

                if ($state.Turn -eq "X") {
                    $state.Turn = "O"
                }
                else {
                    $state.Turn = "X"
                }

                $status.Text = "Player $($state.Turn)'s turn"
            })
        }
    }

    # ----------------------------------------
    # RESTART AND EXIT
    # ----------------------------------------

    $restart = New-Object System.Windows.Forms.Button
    $restart.Text = "Restart"
    $restart.Location = New-Object System.Drawing.Point(10, 465)
    $restart.Size = New-Object System.Drawing.Size(100, 28)
    $form.Controls.Add($restart)

    $restart.Add_Click({
        $timer.Stop()
        $form.Close()
    })

    $back = New-Object System.Windows.Forms.Button
    $back.Text = "Back to Arcade"
    $back.Location = New-Object System.Drawing.Point(490, 465)
    $back.Size = New-Object System.Drawing.Size(120, 28)
    $form.Controls.Add($back)

    $back.Add_Click({
        $timer.Stop()
        $form.Close()
    })

    $form.Add_FormClosing({
        $timer.Stop()
    })

    if ($Game -ne "Tic-Tac-Toe") {
        $timer.Start()
    }

    [void]$form.ShowDialog()
    $timer.Dispose()
    $form.Dispose()
}

# --------------------------------------------
# MAIN ARCADE LAUNCHER
# --------------------------------------------

$main = New-Object System.Windows.Forms.Form
$main.Text = "PowerShell Arcade v0.1"
$main.Size = New-Object System.Drawing.Size(600, 480)
$main.StartPosition = "CenterScreen"
$main.BackColor = [System.Drawing.Color]::FromArgb(16, 24, 40)
$main.ForeColor = [System.Drawing.Color]::White
$main.FormBorderStyle = "FixedSingle"
$main.MaximizeBox = $false

$title = New-Object System.Windows.Forms.Label
$title.Text = "POWERSHELL ARCADE"
$title.Location = New-Object System.Drawing.Point(20, 25)
$title.Size = New-Object System.Drawing.Size(545, 55)
$title.TextAlign = "MiddleCenter"
$title.Font = New-Object System.Drawing.Font("Segoe UI", 25, [System.Drawing.FontStyle]::Bold)
$title.ForeColor = [System.Drawing.Color]::Cyan
$main.Controls.Add($title)

$subtitle = New-Object System.Windows.Forms.Label
$subtitle.Text = "INSERT COIN  |  SELECT GAME"
$subtitle.Location = New-Object System.Drawing.Point(20, 85)
$subtitle.Size = New-Object System.Drawing.Size(545, 30)
$subtitle.TextAlign = "MiddleCenter"
$subtitle.ForeColor = [System.Drawing.Color]::LightGray
$main.Controls.Add($subtitle)

$gameNames = @(
    "Snake",
    "Space Shooter",
    "Breakout",
    "Tic-Tac-Toe"
)

$positions = @(
    @(75, 150),
    @(315, 150),
    @(75, 245),
    @(315, 245)
)

for ($i = 0; $i -lt $gameNames.Count; $i++) {

    $button = New-Object System.Windows.Forms.Button
    $button.Text = $gameNames[$i]
    $button.Location = New-Object System.Drawing.Point(
        $positions[$i][0], $positions[$i][1]
    )
    $button.Size = New-Object System.Drawing.Size(200, 65)
    $button.Font = New-Object System.Drawing.Font("Segoe UI", 13)
    $button.BackColor = [System.Drawing.Color]::FromArgb(35, 50, 75)
    $button.ForeColor = [System.Drawing.Color]::White
    $button.FlatStyle = "Flat"
    $button.Tag = $gameNames[$i]

    $button.Add_Click({
        param($sender, $e)
        Show-ArcadeGame -Game ([string]$sender.Tag)
    })

    $main.Controls.Add($button)
}

$footer = New-Object System.Windows.Forms.Label
$footer.Text = "POWERED BY WINDOWS POWERSHELL"
$footer.Location = New-Object System.Drawing.Point(20, 350)
$footer.Size = New-Object System.Drawing.Size(545, 30)
$footer.TextAlign = "MiddleCenter"
$footer.ForeColor = [System.Drawing.Color]::Gray
$main.Controls.Add($footer)

$exitButton = New-Object System.Windows.Forms.Button
$exitButton.Text = "EXIT"
$exitButton.Location = New-Object System.Drawing.Point(225, 390)
$exitButton.Size = New-Object System.Drawing.Size(120, 35)
$exitButton.BackColor = [System.Drawing.Color]::FromArgb(130, 35, 45)
$exitButton.ForeColor = [System.Drawing.Color]::White
$exitButton.FlatStyle = "Flat"

$exitButton.Add_Click({
    $main.Close()
})

$main.Controls.Add($exitButton)

# Launch arcade
[void]$main.ShowDialog()
$main.Dispose()
