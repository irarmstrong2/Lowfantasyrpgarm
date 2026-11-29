param([string]$ReviewRoot = 'C:/Users/irarm/Documents/Corvasse-review')
$ErrorActionPreference = 'Stop'
$groups = @(
    @{ name='Quays'; folder='quays-completion'; ids=@('doors','strand','five'); labels=@('Reinforcement doors',"Strand's customs sabre",'The five Quays enemies') },
    @{ name='Old Baths'; folder='hub-people'; ids=@('pell','smith','sell','coss','wick','cart'); labels=@('Pell','The smith',"Pell's man",'Master Coss','Wick',"Wick's cart") },
    @{ name='District nights'; folder='district-skies'; ids=@('quays','saltmarket','tanners_row','shambles','weavers_steps','candle_lane','goldsmiths_walk','bourse','lindenhall','outer_ward','treasury','keep'); labels=@('The Quays','Saltmarket',"Tanners' Row",'The Shambles',"Weavers' Steps",'Candle Lane',"Goldsmiths' Walk",'The Bourse','Lindenhall Gardens','The Outer Ward','The Treasury','The Keep') },
    @{ name='Items'; folder='trade-items'; ids=@('strands_tally','dressing','commission_seal','sorns_apron','vanes_thimble'); labels=@("Strand's tally-stick",'Field dressings','Commission seals',"Sorn's apron","Vane's thimble") },
    @{ name='Upper-city surfaces'; folder='upper-surfaces'; ids=@('goldsmiths_walk','bourse','lindenhall','outer_ward','treasury','keep'); labels=@("Goldsmiths' Walk",'The Bourse','Lindenhall Gardens','The Outer Ward','The Treasury','The Keep') }
)
$cards = [System.Text.StringBuilder]::new()
$filters = [System.Text.StringBuilder]::new()
foreach ($group in $groups) {
    $category = [System.Net.WebUtility]::HtmlEncode($group.name)
    [void]$filters.Append("<button data-filter='$category'>$category</button>")
    for ($i=0; $i -lt $group.ids.Count; $i++) {
        $title = [System.Net.WebUtility]::HtmlEncode($group.labels[$i])
        $stem = $group.folder+'/'+$group.ids[$i]
        foreach ($tag in @('before','after')) {
            if (-not (Test-Path -LiteralPath (Join-Path $ReviewRoot "$stem-$tag.png"))) { throw "Missing review image: $stem-$tag.png" }
        }
        [void]$cards.Append("<article data-category='$category'><small>$category</small><h2>$title</h2><div class='pair'><figure class='before'><figcaption>Before</figcaption><a href='$stem-before.png'><img loading='lazy' src='$stem-before.png' alt='$title before'></a></figure><figure class='after'><figcaption>After</figcaption><a href='$stem-after.png'><img loading='lazy' src='$stem-after.png' alt='$title after'></a></figure></div></article>")
    }
}
$html = @"
<!doctype html><html lang='en'><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'><title>Corvasse — art review</title>
<style>body{background:#171d1c;color:#ded8c8;font:17px/1.5 system-ui;margin:0 auto;padding:30px;max-width:1500px}h1{font-size:34px;margin-bottom:8px}h2{margin:6px 0 16px;font-size:23px}small,figcaption{color:#b9ad93}nav{display:flex;gap:8px;flex-wrap:wrap;margin:18px 0}button{font:inherit;background:#303a37;color:#eee5d1;border:1px solid #626c60;padding:8px 14px;border-radius:5px;cursor:pointer}button.active{background:#776344}article{border-top:1px solid #4b5148;padding:24px 0}.pair{display:grid;grid-template-columns:1fr 1fr;gap:14px}figure{margin:0}img{display:block;width:100%;height:auto;background:#252d29}figcaption{padding-bottom:7px}a{color:#cfba87}[hidden]{display:none!important}.only-before .after,.only-after .before{display:none}.only-before .pair,.only-after .pair{grid-template-columns:1fr}p{max-width:1000px}@media(max-width:750px){body{padding:16px}.pair{grid-template-columns:1fr}}</style>
<h1>Corvasse — art review</h1><p>Matched game renders of the Quays, hub people, five item models, district nights and upper-city surfaces. Click any picture to inspect it at full size.</p><p><a href='quays-cells/index.html'>Open the earlier Quays building and waterfront review</a></p>
<nav id='filters'><button data-filter='all' class='active'>Everything</button>$filters</nav><nav id='views'><button data-view='both' class='active'>Side by side</button><button data-view='before'>Before</button><button data-view='after'>After</button></nav><main>$cards</main>
<script>document.querySelectorAll('[data-filter]').forEach(b=>b.onclick=()=>{document.querySelectorAll('[data-filter]').forEach(x=>x.classList.toggle('active',x===b));document.querySelectorAll('article').forEach(a=>a.hidden=b.dataset.filter!=='all'&&a.dataset.category!==b.dataset.filter)});document.querySelectorAll('[data-view]').forEach(b=>b.onclick=()=>{document.body.classList.remove('only-before','only-after');if(b.dataset.view!=='both')document.body.classList.add('only-'+b.dataset.view);document.querySelectorAll('[data-view]').forEach(x=>x.classList.toggle('active',x===b))});</script></html>
"@
[System.IO.File]::WriteAllText((Join-Path $ReviewRoot 'index.html'),$html,[System.Text.UTF8Encoding]::new($false))
Write-Output "Built $($groups.ids.Count) matched comparisons at $ReviewRoot/index.html"
