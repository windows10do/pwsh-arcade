
# ============================================================
# POWERSHELL ARCADE v0.1
# Windows Forms Edition
# Windows PowerShell 5.1+
# ============================================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

[System.Windows.Forms.Application]::EnableVisualStyles()

# ------------------------------------------------------------
# Custom form: disable UI keyboard navigation
# ------------------------------------------------------------

if (-not ("ArcadeFormV01" -as [type])) {
    Add-Type -ReferencedAssemblies @(
        [System.Windows.Forms.Form].Assembly.Location,
        [System.Drawing.Point].Assembly.Location
    ) -TypeDefinition @'
using System;
using System.Windows.Forms;

public class ArcadeFormV01 : Form
{
    public Action<Keys> GameKeyHandler;

    protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
    {
        Keys key = keyData & Keys.KeyCode;

        if (key == Keys.Left ||
            key == Keys.Right ||
            key == Keys.Up ||
            key == Keys.Down ||
            key == Keys.Space ||
            key == Keys.R)
        {
            if (GameKeyHandler != null)
                GameKeyHandler(key);

            return true;
        }

        // Do not allow Tab/arrow navigation in the UI.
        if (key == Keys.Tab)
            return true;

        return base.ProcessCmdKey(ref msg, keyData);
    }

    protected override bool ProcessDialogKey(Keys keyData)
    {
        Keys key = keyData & Keys.KeyCode;

        if (key == Keys.Tab ||
            key == Keys.Left ||
            key == Keys.Right ||
            key == Keys.Up ||
            key == Keys.Down)
            return true;

        return base.ProcessDialogKey(keyData);
    }
}
'@
}

$script:BG = [Drawing.Color]::FromArgb(16,24,40)
$script:GAMEBG = [Drawing.Color]::FromArgb(9,14,25)
$script:BLUE = [Drawing.Color]::FromArgb(35,50,75)

# ------------------------------------------------------------
# COMMON BUTTON
# ------------------------------------------------------------

function New-ArcadeButton {
    param(
        [string]$Text,
        [int]$X,
        [int]$Y,
        [int]$Width,
        [int]$Height
    )

    $b = New-Object Windows.Forms.Button
    $b.Text = $Text
    $b.Location = [Drawing.Point]::new($X,$Y)
    $b.Size = [Drawing.Size]::new($Width,$Height)
    $b.Font = [Drawing.Font]::new("Segoe UI",12)
    $b.BackColor = $script:BLUE
    $b.ForeColor = [Drawing.Color]::White
    $b.FlatStyle = "Flat"
    $b.TabStop = $false

    return $b
}

# ------------------------------------------------------------
# GAME WINDOW
# ------------------------------------------------------------

function Show-ArcadeGame {
    param([string]$Game)

    $form = New-Object ArcadeFormV01
    $form.Text = "PowerShell Arcade - $Game"
    $form.Size = [Drawing.Size]::new(640,520)
    $form.StartPosition = "CenterScreen"
    $form.BackColor = $script:BG
    $form.ForeColor = [Drawing.Color]::White
    $form.FormBorderStyle = "FixedSingle"
    $form.MaximizeBox = $false
    $form.KeyPreview = $true

    $panel = New-Object Windows.Forms.Panel
    $panel.Location = [Drawing.Point]::new(10,10)
    $panel.Size = [Drawing.Size]::new(600,420)
    $panel.BackColor = $script:GAMEBG
    $panel.TabStop = $false
    $form.Controls.Add($panel)

    $status = New-Object Windows.Forms.Label
    $status.Location = [Drawing.Point]::new(10,435)
    $status.Size = [Drawing.Size]::new(600,25)
    $status.ForeColor = [Drawing.Color]::Cyan
    $status.TextAlign = "MiddleCenter"
    $form.Controls.Add($status)

    $timer = New-Object Windows.Forms.Timer
    $state = @{
        Over = $false
        Restart = $false
    }

    # ========================================================
    # SNAKE
    # ========================================================

    if ($Game -eq "Snake") {

        $timer.Interval = 120

        $state.Body = [Collections.ArrayList]::new()
        [void]$state.Body.Add([Drawing.Point]::new(10,10))
        [void]$state.Body.Add([Drawing.Point]::new(9,10))
        [void]$state.Body.Add([Drawing.Point]::new(8,10))

        $state.Direction = "Right"
        $state.Food = [Drawing.Point]::new(18,10)
        $state.Score = 0

        $panel.Add_Paint({
            param($s,$e)

            $g = $e.Graphics
            $g.Clear($script:GAMEBG)

            foreach ($p in $state.Body) {
                $g.FillRectangle(
                    [Drawing.Brushes]::LimeGreen,
                    $p.X*20,$p.Y*20,18,18
                )
            }

            $g.FillEllipse(
                [Drawing.Brushes]::Red,
                $state.Food.X*20,$state.Food.Y*20,18,18
            )

            $g.DrawString(
                "Score: $($state.Score)",
                [Drawing.SystemFonts]::DefaultFont,
                [Drawing.Brushes]::White,5,5
            )

            if ($state.Over) {
                $g.DrawString(
                    "GAME OVER - Press R",
                    [Drawing.Font]::new("Arial",17),
                    [Drawing.Brushes]::Yellow,160,190
                )
            }
        })

        $timer.Add_Tick({

            if ($state.Over) { return }

            $head = $state.Body[0]
            $x = $head.X
            $y = $head.Y

            switch ($state.Direction) {
                "Up" {$y--}
                "Down" {$y++}
                "Left" {$x--}
                "Right" {$x++}
            }

            $next = [Drawing.Point]::new($x,$y)

            if ($x -lt 0 -or $x -ge 30 -or
                $y -lt 0 -or $y -ge 21) {
                $state.Over = $true
                $timer.Stop()
                $panel.Invalidate()
                return
            }

            $eating = (
                $next.X -eq $state.Food.X -and
                $next.Y -eq $state.Food.Y
            )

            $limit = $state.Body.Count
            if (-not $eating) {$limit--}

            for ($i=0; $i -lt $limit; $i++) {
                if ($state.Body[$i] -eq $next) {
                    $state.Over = $true
                    $timer.Stop()
                    $panel.Invalidate()
                    return
                }
            }

            [void]$state.Body.Insert(0,$next)

            if ($eating) {
                $state.Score += 10

                do {
                    $food = [Drawing.Point]::new(
                        (Get-Random -Minimum 0 -Maximum 30),
                        (Get-Random -Minimum 0 -Maximum 21)
                    )
                } while ($state.Body.Contains($food))

                $state.Food = $food
            }
            else {
                $state.Body.RemoveAt($state.Body.Count-1)
            }

            $status.Text = "Snake | Score: $($state.Score)"
            $panel.Invalidate()
        })

        $form.GameKeyHandler = {
            param($key)

            if ($state.Over) {
                if ($key -eq "R") {
                    $state.Restart = $true
                    $form.Close()
                }
                return
            }

            switch ($key) {
                "Up" {
                    if ($state.Direction -ne "Down") {
                        $state.Direction = "Up"
                    }
                }
                "Down" {
                    if ($state.Direction -ne "Up") {
                        $state.Direction = "Down"
                    }
                }
                "Left" {
                    if ($state.Direction -ne "Right") {
                        $state.Direction = "Left"
                    }
                }
                "Right" {
                    if ($state.Direction -ne "Left") {
                        $state.Direction = "Right"
                    }
                }
            }
        }
    }

    # ========================================================
    # SPACE SHOOTER
    # ========================================================

    elseif ($Game -eq "Space Shooter") {

        $timer.Interval = 30

        $state.PlayerX = 300
        $state.Bullets = [Collections.ArrayList]::new()
        $state.Enemies = [Collections.ArrayList]::new()
        $state.Score = 0
        $state.Tick = 0
        $state.Cooldown = 0

        $panel.Add_Paint({
            param($s,$e)

            $g = $e.Graphics
            $g.Clear([Drawing.Color]::FromArgb(5,8,22))

            $points = [Drawing.Point[]]@(
                [Drawing.Point]::new($state.PlayerX,365),
                [Drawing.Point]::new($state.PlayerX-18,400),
                [Drawing.Point]::new($state.PlayerX+18,400)
            )

            $g.FillPolygon([Drawing.Brushes]::Cyan,$points)

            foreach ($b in $state.Bullets) {
                $g.FillRectangle(
                    [Drawing.Brushes]::Yellow,
                    $b.X,$b.Y,5,12
                )
            }

            foreach ($enemy in $state.Enemies) {
                $g.FillEllipse(
                    [Drawing.Brushes]::Red,
                    $enemy.X-12,$enemy.Y-12,24,24
                )
            }

            $g.DrawString(
                "Score: $($state.Score)",
                [Drawing.SystemFonts]::DefaultFont,
                [Drawing.Brushes]::White,5,5
            )

            if ($state.Over) {
                $g.DrawString(
                    "GAME OVER - Press R",
                    [Drawing.Font]::new("Arial",17),
                    [Drawing.Brushes]::Yellow,160,190
                )
            }
        })

        $timer.Add_Tick({

            if ($state.Over) {return}

            $state.Tick++
            $state.Cooldown--

            if ($state.Tick % 30 -eq 0) {
                [void]$state.Enemies.Add(@{
                    X = Get-Random -Minimum 20 -Maximum 580
                    Y = 0
                })
            }

            for ($i=$state.Bullets.Count-1; $i -ge 0; $i--) {
                $b = $state.Bullets[$i]
                $b.Y -= 12

                if ($b.Y -lt 0) {
                    $state.Bullets.RemoveAt($i)
                }
            }

            for ($i=$state.Enemies.Count-1; $i -ge 0; $i--) {

                $enemy = $state.Enemies[$i]
                $enemy.Y += 4

                if ($enemy.Y -ge 350 -and
                    [Math]::Abs($enemy.X-$state.PlayerX) -lt 25) {
                    $state.Over = $true
                    $timer.Stop()
                    break
                }

                if ($enemy.Y -gt 420) {
                    $state.Over = $true
                    $timer.Stop()
                    break
                }

                for ($j=$state.Bullets.Count-1; $j -ge 0; $j--) {
                    $b = $state.Bullets[$j]

                    if ([Math]::Abs($b.X-$enemy.X) -lt 15 -and
                        [Math]::Abs($b.Y-$enemy.Y) -lt 15) {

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

        $form.GameKeyHandler = {
            param($key)

            if ($state.Over) {
                if ($key -eq "R") {
                    $state.Restart = $true
                    $form.Close()
                }
                return
            }

            switch ($key) {
                "Left" {
                    $state.PlayerX = [Math]::Max(20,$state.PlayerX-15)
                }
                "Right" {
                    $state.PlayerX = [Math]::Min(580,$state.PlayerX+15)
                }
                "Space" {
                    if ($state.Cooldown -le 0) {
                        [void]$state.Bullets.Add(@{
                            X = $state.PlayerX
                            Y = 365
                        })
                        $state.Cooldown = 7
                    }
                }
            }
        }
    }

    # ========================================================
    # BREAKOUT
    # ========================================================

    elseif ($Game -eq "Breakout") {

        $timer.Interval = 20

        $state.BallX = 300
        $state.BallY = 300
        $state.DX = 4
        $state.DY = -4
        $state.PaddleX = 250
        $state.Score = 0
        $state.Lives = 3
        $state.Bricks = [Collections.ArrayList]::new()

        for ($row=0; $row -lt 5; $row++) {
            for ($col=0; $col -lt 10; $col++) {
                [void]$state.Bricks.Add(@{
                    X = 10+($col*58)
                    Y = 30+($row*27)
                    W = 52
                    H = 20
                })
            }
        }

        $panel.Add_Paint({
            param($s,$e)

            $g = $e.Graphics
            $g.Clear($script:GAMEBG)

            foreach ($brick in $state.Bricks) {
                $g.FillRectangle(
                    [Drawing.Brushes]::DeepSkyBlue,
                    $brick.X,$brick.Y,$brick.W,$brick.H
                )
            }

            $g.FillRectangle(
                [Drawing.Brushes]::White,
                $state.PaddleX,390,100,12
            )

            $g.FillEllipse(
                [Drawing.Brushes]::Yellow,
                $state.BallX-7,$state.BallY-7,14,14
            )

            $g.DrawString(
                "Score: $($state.Score) Lives: $($state.Lives)",
                [Drawing.SystemFonts]::DefaultFont,
                [Drawing.Brushes]::White,5,5
            )

            if ($state.Over) {
                $message = "GAME OVER"
                if ($state.Bricks.Count -eq 0) {$message = "YOU WIN!"}

                $g.DrawString(
                    "$message - Press R",
                    [Drawing.Font]::new("Arial",17),
                    [Drawing.Brushes]::Yellow,155,190
                )
            }
        })

        $timer.Add_Tick({

            if ($state.Over) {return}

            $state.BallX += $state.DX
            $state.BallY += $state.DY

            if ($state.BallX -le 7 -or $state.BallX -ge 593) {
                $state.DX = -$state.DX
            }

            if ($state.BallY -le 7) {
                $state.DY = [Math]::Abs($state.DY)
            }

            if ($state.DY -gt 0 -and
                $state.BallY -ge 380 -and
                $state.BallY -le 402 -and
                $state.BallX -ge $state.PaddleX -and
                $state.BallX -le ($state.PaddleX+100)) {

                $state.DY = -[Math]::Abs($state.DY)
                $offset = ($state.BallX-($state.PaddleX+50))/50
                $state.DX = [Math]::Max(-6,[Math]::Min(6,$offset*5))
            }

            if ($state.BallY -gt 420) {

                $state.Lives--

                if ($state.Lives -le 0) {
                    $state.Over = $true
                    $timer.Stop()
                }
                else {
                    $state.BallX = 300
                    $state.BallY = 300
                    $state.DX = 4
                    $state.DY = -4
                }
            }

            for ($i=$state.Bricks.Count-1; $i -ge 0; $i--) {

                $brick = $state.Bricks[$i]

                if ($state.BallX -ge $brick.X -and
                    $state.BallX -le ($brick.X+$brick.W) -and
                    $state.BallY -ge $brick.Y -and
                    $state.BallY -le ($brick.Y+$brick.H)) {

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

        $form.GameKeyHandler = {
            param($key)

            if ($state.Over) {
                if ($key -eq "R") {
                    $state.Restart = $true
                    $form.Close()
                }
                return
            }

            switch ($key) {
                "Left" {
                    $state.PaddleX = [Math]::Max(0,$state.PaddleX-25)
                }
                "Right" {
                    $state.PaddleX = [Math]::Min(500,$state.PaddleX+25)
                }
            }
        }
    }

    # ========================================================
    # TIC TAC TOE
    # ========================================================

    elseif ($Game -eq "Tic-Tac-Toe") {

        $panel.Visible = $false

        $state.Board = @("","","","","","","","","")
        $state.Turn = "X"
        $state.Finished = $false

        $status.Text = "Player X's turn"

        $buttons = @()

        for ($i=0; $i -lt 9; $i++) {

            $button = New-Object Windows.Forms.Button
            $button.Size = [Drawing.Size]::new(115,105)
            $button.Location = [Drawing.Point]::new(
                (85+(($i%3)*120)),
                (20+([Math]::Floor($i/3)*110))
            )
            $button.Font = [Drawing.Font]::new("Arial",30)
            $button.BackColor = $script:BLUE
            $button.ForeColor = [Drawing.Color]::White
            $button.FlatStyle = "Flat"
            $button.TabStop = $false
            $button.Tag = $i

            $form.Controls.Add($button)
            $buttons += $button

            $button.Add_Click({

                param($sender,$e)

                $index = [int]$sender.Tag

                if ($state.Finished -or $state.Board[$index] -ne "") {
                    return
                }

                $state.Board[$index] = $state.Turn
                $sender.Text = $state.Turn

                $wins = @(
                    @(0,1,2),@(3,4,5),@(6,7,8),
                    @(0,3,6),@(1,4,7),@(2,5,8),
                    @(0,4,8),@(2,4,6)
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

                if (@($state.Board | Where-Object {$_ -eq ""}).Count -eq 0) {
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

        $state.ResetTic = {
            $state.Board = @("","","","","","","","","")
            $state.Turn = "X"
            $state.Finished = $false

            foreach ($b in $buttons) {
                $b.Text = ""
            }

            $status.Text = "Player X's turn"
        }
    }

    # --------------------------------------------------------
    # RESTART BUTTON
    # --------------------------------------------------------

    $restartButton = New-ArcadeButton "Restart" 10 465 100 28
    $form.Controls.Add($restartButton)

    $restartButton.Add_Click({

        if ($Game -eq "Tic-Tac-Toe") {
            & $state.ResetTic
        }
        else {
            $state.Restart = $true
            $timer.Stop()
            $form.Close()
        }
    })

    # --------------------------------------------------------
    # BACK BUTTON
    # --------------------------------------------------------

    $backButton = New-ArcadeButton "Back to Arcade" 480 465 130 28
    $form.Controls.Add($backButton)

    $backButton.Add_Click({
        $timer.Stop()
        $form.Close()
    })

    # --------------------------------------------------------
    # START
    # --------------------------------------------------------

    if ($Game -ne "Tic-Tac-Toe") {
        $timer.Start()
    }

    $form.Add_Shown({
        $form.Activate()
    })

    [void]$form.ShowDialog()

    $timer.Stop()
    $timer.Dispose()
    $form.Dispose()

    if ($state.Restart) {
        Show-ArcadeGame -Game $Game
    }
}

# ============================================================
# MAIN LAUNCHER
# ============================================================

$main = New-Object ArcadeFormV01
$main.Text = "PowerShell Arcade v0.1"
$main.Size = [Drawing.Size]::new(600,480)
$main.StartPosition = "CenterScreen"
$main.BackColor = $script:BG
$main.ForeColor = [Drawing.Color]::White
$main.FormBorderStyle = "FixedSingle"
$main.MaximizeBox = $false
$main.KeyPreview = $true

$title = New-Object Windows.Forms.Label
$title.Text = "POWERSHELL ARCADE"
$title.Location = [Drawing.Point]::new(20,25)
$title.Size = [Drawing.Size]::new(545,55)
$title.TextAlign = "MiddleCenter"
$title.Font = [Drawing.Font]::new(
    "Segoe UI",25,[Drawing.FontStyle]::Bold
)
$title.ForeColor = [Drawing.Color]::Cyan
$main.Controls.Add($title)

$subtitle = New-Object Windows.Forms.Label
$subtitle.Text = "INSERT COIN  |  SELECT GAME"
$subtitle.Location = [Drawing.Point]::new(20,85)
$subtitle.Size = [Drawing.Size]::new(545,30)
$subtitle.TextAlign = "MiddleCenter"
$subtitle.ForeColor = [Drawing.Color]::LightGray
$main.Controls.Add($subtitle)

$gameNames = @(
    "Snake",
    "Space Shooter",
    "Breakout",
    "Tic-Tac-Toe"
)

$positions = @(
    @(75,150),
    @(315,150),
    @(75,245),
    @(315,245)
)

for ($i=0; $i -lt 4; $i++) {

    $button = New-ArcadeButton `
        $gameNames[$i] `
        $positions[$i][0] `
        $positions[$i][1] `
        200 65

    $button.Font = [Drawing.Font]::new("Segoe UI",13)
    $button.Tag = $gameNames[$i]

    $button.Add_Click({
        param($sender,$e)
        Show-ArcadeGame -Game ([string]$sender.Tag)
    })

    $main.Controls.Add($button)
}

$footer = New-Object Windows.Forms.Label
$footer.Text = "POWERED BY WINDOWS POWERSHELL"
$footer.Location = [Drawing.Point]::new(20,350)
$footer.Size = [Drawing.Size]::new(545,30)
$footer.TextAlign = "MiddleCenter"
$footer.ForeColor = [Drawing.Color]::Gray
$main.Controls.Add($footer)

$exitButton = New-ArcadeButton "EXIT" 225 390 120 35
$exitButton.BackColor = [Drawing.Color]::FromArgb(130,35,45)

$exitButton.Add_Click({
    $main.Close()
})

$main.Controls.Add($exitButton)

[void]$main.ShowDialog()
$main.Dispose()
