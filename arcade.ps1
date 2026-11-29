
# ============================================================
# PowerShell Arcade v0.1
# WinForms Edition - Fixed Keyboard Input
# Windows PowerShell 5.1+
# ============================================================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

[System.Windows.Forms.Application]::EnableVisualStyles()

# ------------------------------------------------------------
# Custom form: capture arrow keys, space and R
# ------------------------------------------------------------

if (-not ("ArcadeFormV01" -as [type])) {
    $source = @'
using System;
using System.Windows.Forms;

public class ArcadeFormV01 : Form
{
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
            this.OnKeyDown(new KeyEventArgs(keyData));
            return true;
        }

        return base.ProcessCmdKey(ref msg, keyData);
    }
}
'@

    Add-Type -TypeDefinition $source -ReferencedAssemblies @(
        [System.Windows.Forms.Form].Assembly.Location,
        [System.Drawing.Point].Assembly.Location
    )
}

# ------------------------------------------------------------
# COLORS
# ------------------------------------------------------------

$script:ArcadeBackground = [System.Drawing.Color]::FromArgb(16,24,40)
$script:GameBackground = [System.Drawing.Color]::FromArgb(9,14,25)
$script:ArcadeBlue = [System.Drawing.Color]::FromArgb(35,50,75)
$script:ArcadeCyan = [System.Drawing.Color]::Cyan

# ------------------------------------------------------------
# GAME WINDOW
# ------------------------------------------------------------

function Show-ArcadeGame {

    param([string]$Game)

    $form = New-Object ArcadeFormV01
    $form.Text = "PowerShell Arcade - $Game"
    $form.Size = [System.Drawing.Size]::new(640,520)
    $form.StartPosition = "CenterScreen"
    $form.BackColor = $script:ArcadeBackground
    $form.ForeColor = [System.Drawing.Color]::White
    $form.FormBorderStyle = "FixedSingle"
    $form.MaximizeBox = $false
    $form.KeyPreview = $true

    $panel = New-Object System.Windows.Forms.Panel
    $panel.Location = [System.Drawing.Point]::new(10,10)
    $panel.Size = [System.Drawing.Size]::new(600,420)
    $panel.BackColor = $script:GameBackground
    $form.Controls.Add($panel)

    $status = New-Object System.Windows.Forms.Label
    $status.Location = [System.Drawing.Point]::new(10,435)
    $status.Size = [System.Drawing.Size]::new(600,25)
    $status.ForeColor = $script:ArcadeCyan
    $status.TextAlign = "MiddleCenter"
    $status.Font = [System.Drawing.Font]::new("Segoe UI",10)
    $form.Controls.Add($status)

    $timer = New-Object System.Windows.Forms.Timer
    $state = @{
        Over = $false
        Restart = $false
    }

    # ========================================================
    # SNAKE
    # ========================================================

    if ($Game -eq "Snake") {

        $timer.Interval = 120

        $state.Body = [System.Collections.ArrayList]::new()
        [void]$state.Body.Add([System.Drawing.Point]::new(10,10))
        [void]$state.Body.Add([System.Drawing.Point]::new(9,10))
        [void]$state.Body.Add([System.Drawing.Point]::new(8,10))

        $state.Direction = "Right"
        $state.Food = [System.Drawing.Point]::new(18,10)
        $state.Score = 0

        $panel.Add_Paint({
            param($sender,$e)

            $g = $e.Graphics
            $g.Clear($script:GameBackground)

            foreach ($p in $state.Body) {
                $g.FillRectangle(
                    [System.Drawing.Brushes]::LimeGreen,
                    $p.X * 20,$p.Y * 20,18,18
                )
            }

            $g.FillEllipse(
                [System.Drawing.Brushes]::Red,
                $state.Food.X * 20,$state.Food.Y * 20,18,18
            )

            $g.DrawString(
                "Score: $($state.Score)",
                [System.Drawing.SystemFonts]::DefaultFont,
                [System.Drawing.Brushes]::White,5,5
            )

            if ($state.Over) {
                $font = [System.Drawing.Font]::new("Arial",17)
                $g.DrawString(
                    "GAME OVER - Press R",
                    $font,[System.Drawing.Brushes]::Yellow,160,190
                )
                $font.Dispose()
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

            $next = [System.Drawing.Point]::new($x,$y)

            if ($x -lt 0 -or $x -ge 30 -or
                $y -lt 0 -or $y -ge 21) {
                $state.Over = $true
                $timer.Stop()
                $panel.Invalidate()
                return
            }

            $eating = ($next.X -eq $state.Food.X -and
                       $next.Y -eq $state.Food.Y)

            $checkCount = $state.Body.Count
            if (-not $eating) { $checkCount-- }

            for ($i=0; $i -lt $checkCount; $i++) {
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
                    $fx = Get-Random -Minimum 0 -Maximum 30
                    $fy = Get-Random -Minimum 0 -Maximum 21
                    $food = [System.Drawing.Point]::new($fx,$fy)
                } while ($state.Body.Contains($food))

                $state.Food = $food
            }
            else {
                $state.Body.RemoveAt($state.Body.Count-1)
            }

            $status.Text = "Snake | Score: $($state.Score)"
            $panel.Invalidate()
        })

        $form.Add_KeyDown({
            param($sender,$e)

            if ($state.Over) {
                if ($e.KeyCode -eq "R") {
                    $state.Restart = $true
                    $form.Close()
                }
                return
            }

            switch ($e.KeyCode) {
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
        })
    }

    # ========================================================
    # SPACE SHOOTER
    # ========================================================

    elseif ($Game -eq "Space Shooter") {

        $timer.Interval = 30

        $state.PlayerX = 300
        $state.Bullets = [System.Collections.ArrayList]::new()
        $state.Enemies = [System.Collections.ArrayList]::new()
        $state.Score = 0
        $state.Tick = 0
        $state.Cooldown = 0

        $panel.Add_Paint({
            param($sender,$e)

            $g = $e.Graphics
            $g.Clear([System.Drawing.Color]::FromArgb(5,8,22))

            $points = [System.Drawing.Point[]]@(
                [System.Drawing.Point]::new($state.PlayerX,365),
                [System.Drawing.Point]::new($state.PlayerX-18,400),
                [System.Drawing.Point]::new($state.PlayerX+18,400)
            )

            $g.FillPolygon([System.Drawing.Brushes]::Cyan,$points)

            foreach ($b in $state.Bullets) {
                $g.FillRectangle(
                    [System.Drawing.Brushes]::Yellow,
                    $b.X,$b.Y,5,12
                )
            }

            foreach ($enemy in $state.Enemies) {
                $g.FillEllipse(
                    [System.Drawing.Brushes]::Red,
                    $enemy.X-12,$enemy.Y-12,24,24
                )
            }

            $g.DrawString(
                "Score: $($state.Score)",
                [System.Drawing.SystemFonts]::DefaultFont,
                [System.Drawing.Brushes]::White,5,5
            )

            if ($state.Over) {
                $font = [System.Drawing.Font]::new("Arial",17)
                $g.DrawString(
                    "GAME OVER - Press R",
                    $font,[System.Drawing.Brushes]::Yellow,160,190
                )
                $font.Dispose()
            }
        })

        $timer.Add_Tick({

            if ($state.Over) { return }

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

        $form.Add_KeyDown({
            param($sender,$e)

            if ($state.Over) {
                if ($e.KeyCode -eq "R") {
                    $state.Restart = $true
                    $form.Close()
                }
                return
            }

            switch ($e.KeyCode) {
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
        })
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

        $state.Bricks = [System.Collections.ArrayList]::new()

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
            param($sender,$e)

            $g = $e.Graphics
            $g.Clear($script:GameBackground)

            foreach ($brick in $state.Bricks) {
                $g.FillRectangle(
                    [System.Drawing.Brushes]::DeepSkyBlue,
                    $brick.X,$brick.Y,$brick.W,$brick.H
                )
            }

            $g.FillRectangle(
                [System.Drawing.Brushes]::White,
                $state.PaddleX,390,100,12
            )

            $g.FillEllipse(
                [System.Drawing.Brushes]::Yellow,
                $state.BallX-7,$state.BallY-7,14,14
            )

            $g.DrawString(
                "Score: $($state.Score)  Lives: $($state.Lives)",
                [System.Drawing.SystemFonts]::DefaultFont,
                [System.Drawing.Brushes]::White,5,5
            )

            if ($state.Over) {
                $message = "GAME OVER"
                if ($state.Bricks.Count -eq 0) {
                    $message = "YOU WIN!"
                }

                $font = [System.Drawing.Font]::new("Arial",17)
                $g.DrawString(
                    "$message - Press R",
                    $font,[System.Drawing.Brushes]::Yellow,155,190
                )
                $font.Dispose()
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

        $form.Add_KeyDown({
            param($sender,$e)

            if ($state.Over) {
                if ($e.KeyCode -eq "R") {
                    $state.Restart = $true
                    $form.Close()
                }
                return
            }

            switch ($e.KeyCode) {
                "Left" {
                    $state.PaddleX = [Math]::Max(0,$state.PaddleX-25)
                }
                "Right" {
                    $state.PaddleX = [Math]::Min(500,$state.PaddleX+25)
                }
            }
        })
    }

    # ========================================================
    # TIC-TAC-TOE
    # ========================================================

    elseif ($Game -eq "Tic-Tac-Toe") {

        $panel.Visible = $false
        $panel.Enabled = $false

        $state.Board = @("","","","","","","","","")
        $state.Turn = "X"
        $state.Finished = $false

        $status.Text = "Player X's turn"

        $buttons = @()

        for ($i=0; $i -lt 9; $i++) {

            $button = New-Object System.Windows.Forms.Button
            $button.Size = [System.Drawing.Size]::new(115,105)
            $button.Location = [System.Drawing.Point]::new(
                (85+(($i%3)*120)),
                (20+([Math]::Floor($i/3)*110))
            )

            $button.Font = [System.Drawing.Font]::new("Arial",30)
            $button.BackColor = $script:ArcadeBlue
            $button.ForeColor = [System.Drawing.Color]::White
            $button.FlatStyle = "Flat"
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

        # Tic-Tac-Toe restart
        $restartTic = {
            $state.Board = @("","","","","","","","","")
            $state.Turn = "X"
            $state.Finished = $false

            foreach ($b in $buttons) {
                $b.Text = ""
            }

            $status.Text = "Player X's turn"
        }

        $form.Tag = $restartTic
    }

    # ========================================================
    # RESTART / BACK BUTTONS
    # ========================================================

    $restartButton = New-Object System.Windows.Forms.Button
    $restartButton.Text = "Restart"
    $restartButton.Location = [System.Drawing.Point]::new(10,465)
    $restartButton.Size = [System.Drawing.Size]::new(100,28)
    $form.Controls.Add($restartButton)

    $restartButton.Add_Click({

        if ($Game -eq "Tic-Tac-Toe") {
            & $form.Tag
        }
        else {
            $state.Restart = $true
            $timer.Stop()
            $form.Close()
        }
    })

    $backButton = New-Object System.Windows.Forms.Button
    $backButton.Text = "Back to Arcade"
    $backButton.Location = [System.Drawing.Point]::new(480,465)
    $backButton.Size = [System.Drawing.Size]::new(130,28)
    $form.Controls.Add($backButton)

    $backButton.Add_Click({
        $timer.Stop()
        $form.Close()
    })

    $form.Add_FormClosing({
        $timer.Stop()
    })

    if ($Game -ne "Tic-Tac-Toe") {
        $timer.Start()
    }

    $form.Add_Shown({
        $form.Activate()
        $form.Focus()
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
# MAIN ARCADE LAUNCHER
# ============================================================

$main = New-Object ArcadeFormV01
$main.Text = "PowerShell Arcade v0.1"
$main.Size = [System.Drawing.Size]::new(600,480)
$main.StartPosition = "CenterScreen"
$main.BackColor = $script:ArcadeBackground
$main.ForeColor = [System.Drawing.Color]::White
$main.FormBorderStyle = "FixedSingle"
$main.MaximizeBox = $false

$title = New-Object System.Windows.Forms.Label
$title.Text = "POWERSHELL ARCADE"
$title.Location = [System.Drawing.Point]::new(20,25)
$title.Size = [System.Drawing.Size]::new(545,55)
$title.TextAlign = "MiddleCenter"
$title.Font = [System.Drawing.Font]::new(
    "Segoe UI",25,[System.Drawing.FontStyle]::Bold
)
$title.ForeColor = $script:ArcadeCyan
$main.Controls.Add($title)

$subtitle = New-Object System.Windows.Forms.Label
$subtitle.Text = "INSERT COIN  |  SELECT GAME"
$subtitle.Location = [System.Drawing.Point]::new(20,85)
$subtitle.Size = [System.Drawing.Size]::new(545,30)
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
    @(75,150),
    @(315,150),
    @(75,245),
    @(315,245)
)

for ($i=0; $i -lt $gameNames.Count; $i++) {

    $button = New-Object System.Windows.Forms.Button
    $button.Text = $gameNames[$i]
    $button.Location = [System.Drawing.Point]::new(
        $positions[$i][0],$positions[$i][1]
    )
    $button.Size = [System.Drawing.Size]::new(200,65)
    $button.Font = [System.Drawing.Font]::new("Segoe UI",13)
    $button.BackColor = $script:ArcadeBlue
    $button.ForeColor = [System.Drawing.Color]::White
    $button.FlatStyle = "Flat"
    $button.Tag = $gameNames[$i]

    $button.Add_Click({
        param($sender,$e)
        Show-ArcadeGame -Game ([string]$sender.Tag)
    })

    $main.Controls.Add($button)
}

$footer = New-Object System.Windows.Forms.Label
$footer.Text = "POWERED BY WINDOWS POWERSHELL"
$footer.Location = [System.Drawing.Point]::new(20,350)
$footer.Size = [System.Drawing.Size]::new(545,30)
$footer.TextAlign = "MiddleCenter"
$footer.ForeColor = [System.Drawing.Color]::Gray
$main.Controls.Add($footer)

$exitButton = New-Object System.Windows.Forms.Button
$exitButton.Text = "EXIT"
$exitButton.Location = [System.Drawing.Point]::new(225,390)
$exitButton.Size = [System.Drawing.Size]::new(120,35)
$exitButton.BackColor = [System.Drawing.Color]::FromArgb(130,35,45)
$exitButton.ForeColor = [System.Drawing.Color]::White
$exitButton.FlatStyle = "Flat"

$exitButton.Add_Click({
    $main.Close()
})

$main.Controls.Add($exitButton)

[void]$main.ShowDialog()
$main.Dispose()
