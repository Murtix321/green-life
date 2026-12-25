"""Zilpano çalışma kitabını üretir: python3 excel_yap.py cikti.xlsx [--ornek]"""
import json, sys, random, datetime as dt, pathlib
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from openpyxl.utils import get_column_letter as L
from openpyxl.worksheet.datavalidation import DataValidation
from openpyxl.formatting.rule import FormulaRule, CellIsRule
from openpyxl.worksheet.properties import PageSetupProperties
from openpyxl.chart import BarChart, Reference

S = json.loads((pathlib.Path(__file__).parent.parent/'src/sema.json').read_text('utf8'))
R0, HR, RN = S['ilkSatir'], S['baslikSatiri'], S['sonSatir']
STIL = 600   # biçimlendirilmiş boş satır sayısı
F = 'Arial'; MAVI='123C8C'; GIRIS='FFFBE6'; ACIK='E8EDF7'
ince = Side(style='thin', color='D5DAE5'); kutu = Border(ince, ince, ince, ince)
PARA='#,##0.00;[Red]-#,##0.00;"-"'; TARIH='dd.mm.yyyy'
FMT={'para':PARA,'tarih':TARIH,'sayi':'General','metin':'@','secim':'@'}

def baslik(ws, ad, ipucu, n):
    ws.sheet_view.showGridLines=False
    ws['A1']=ad; ws['A1'].font=Font(name=F,size=16,bold=True,color=MAVI)
    ws['A2']=ipucu; ws['A2'].font=Font(name=F,size=10,color='5B6478')
    ws.row_dimensions[1].height=26
def hucre_baslik(c, t):
    c.value=t; c.font=Font(name=F,size=10,bold=True,color='FFFFFF'); c.fill=PatternFill('solid',fgColor=MAVI)
    c.alignment=Alignment(horizontal='center',vertical='center',wrap_text=True); c.border=kutu

def sayfa_kur(wb, k):
    d=S['sayfalar'][k]; ws=wb.create_sheet(d['sayfa']); baslik(ws,d['sayfa'],d['ipucu'],0)
    for i,kol in enumerate(d['kolonlar'],1):
        hucre_baslik(ws.cell(HR,i), kol[1]+(' *' if len(kol)>4 and kol[4] else ''))
        ws.column_dimensions[L(i)].width=kol[3]
        for r in range(R0,R0+(200 if k=='daireler' else STIL)):
            c=ws.cell(r,i); c.number_format=FMT[kol[2]]; c.font=Font(name=F,size=10,color='0000FF')
            c.fill=PatternFill('solid',fgColor=GIRIS); c.border=kutu
            c.alignment=Alignment(horizontal='right' if kol[2] in('para','sayi') else 'left',vertical='center')
        rng=f'{L(i)}{R0}:{L(i)}{RN}'
        if kol[2]=='secim':
            v=DataValidation(type='list',formula1='"'+','.join(kol[5])+'"',allow_blank=True); v.errorStyle='stop' if kol[0] in('yol','yon','durum','onemli') else 'warning'
            v.error='Lütfen listeden seçin.'; v.errorTitle='Zilpano'; ws.add_data_validation(v); v.add(rng)
        elif kol[2]=='tarih':
            v=DataValidation(type='date',operator='greaterThan',formula1='36526',allow_blank=True); v.error='Tarihi 24.12.2026 biçiminde yazın.'; v.errorTitle='Zilpano'; ws.add_data_validation(v); v.add(rng)
        elif kol[2]=='para':
            v=DataValidation(type='decimal',operator='greaterThan' if len(kol)>4 and kol[4] else 'greaterThan',formula1='0' if len(kol)>4 and kol[4] else '-1000000000',allow_blank=True); v.error='Buraya yalnız sayı yazın.'; v.errorTitle='Zilpano'; ws.add_data_validation(v); v.add(rng)
    ws.freeze_panes=ws.cell(R0,2); ws.row_dimensions[HR].height=30
    if k!='sayim' and k!='butce' and k!='bakim': ws.auto_filter.ref=f'A{HR}:{L(len(d["kolonlar"]))}{RN}'
    ws.page_setup.orientation='landscape'; ws.page_setup.fitToWidth=1; ws.page_setup.fitToHeight=0; ws.sheet_properties.pageSetUpPr.fitToPage=True
    ws.print_title_rows=f'{HR}:{HR}'
    return ws

def rng(k,a):
    d=S['sayfalar'][k]; i=[x[0] for x in d['kolonlar']].index(a)+1
    return f"'{d['sayfa']}'!${L(i)}${R0}:${L(i)}${RN}"
AY=[a[0] for a in S['ayarlar']['alanlar']]
def ayar(a): return f"Ayarlar!$B${R0+AY.index(a)}"
def kasa(yol, once):
    """once tarihinden önceki tüm hareketlerle kasa bakiyesi (yol: Nakit/Banka)"""
    o=f'"<"&{once}'; g=lambda a:rng('giderler',a)
    diger='Banka' if yol=='Nakit' else 'Nakit'
    return (f"{ayar('devir'+yol)}+SUMIFS({rng('tahsilat','tutar')},{rng('tahsilat','yol')},\"{yol}\",{rng('tahsilat','tarih')},{o})"
      f"+SUMIFS({rng('gelirler','tutar')},{rng('gelirler','yol')},\"{yol}\",{rng('gelirler','tarih')},{o})"
      f"-SUMIFS({g('tutar')},{g('yol')},\"{yol}\",{g('odeme')},{o})"
      f"-SUMIFS({g('tutar')},{g('yol')},\"{yol}\",{g('odeme')},\"=\",{g('tarih')},{o})"
      f"+SUMIFS({rng('transfer','tutar')},{rng('transfer','yon')},\"{diger} > {yol}\",{rng('transfer','tarih')},{o})"
      f"-SUMIFS({rng('transfer','tutar')},{rng('transfer','yon')},\"{yol} > {diger}\",{rng('transfer','tarih')},{o})")
def fx(c, f, fmt=PARA, bold=False):
    c.value=f; c.number_format=fmt; c.font=Font(name=F,size=10,bold=bold); c.border=kutu; c.alignment=Alignment(horizontal='right')

def kur(ornek,n_daire=12):
    wb=Workbook(); b=wb.active; b.title='Başla'; b.sheet_view.showGridLines=False
    b.column_dimensions['A'].width=24; b.column_dimensions['B'].width=96
    b['A1']='Zilpano'; b['A1'].font=Font(name=F,size=22,bold=True,color=MAVI)
    b['A2']='Apartman defteri. Bu dosya ile uygulama aynı veriyi kullanır.'; b['A2'].font=Font(name=F,size=11,color='5B6478')
    sat=[('NASIL ÇALIŞIR',''),
     ('Sarı hücreler','Siz yazarsınız. Yıldızlı (*) sütunlar zorunludur.'),
     ('Beyaz hücreler','Formüldür, kendiliğinden hesaplanır. Dokunmayın.'),
     ('Kaydet','Dosya kaydedilince uygulama birkaç saniyede güncellenir (Ctrl+S). Windows\'ta program açıkken dosyayı sizin yerinize kaydeder.'),
     ('Sayfa ve sütun adları','Değiştirmeyin, sütun eklemeyin. Uygulama bu düzeni okur. Satırları sıralayabilir ve silebilirsiniz.'),
     ('',''),('İLK KURULUM',''),
     ('1. Ayarlar','Apartman adı, IBAN, başlangıç tarihi ve devreden kasayı yazın.'),
     ('2. Daireler','Daireleri, telefonları ve aylık aidatı girin.'),
     ('3. Borçlar','Her ay bir satır: tarih, TÜMÜ, Aidat, tutar. Uygulamadaki "Aidat oluştur" düğmesi de aynısını yapar.'),
     ('4. Tahsilat','Ödeme geldikçe bir satır yazın.'),
     ('5. Giderler','Harcamaları ve veresiye aldıklarınızı yazın.'),
     ('',''),('ÖRNEK SATIRLAR',''),
     ('Borçlar','01.12.2026 | TÜMÜ | Aidat | 1.500,00 | 10.12.2026 | Aralık 2026 aidatı'),
     ('Tahsilat','08.12.2026 | 3 | 1.500,00 | Banka | (boş) | Aralık aidatı'),
     ('Giderler','05.12.2026 | Bakım Onarım | Yıldız Nalbur | 2.400,00 | Veresiye | 05.01.2027 | (boş) | (boş) | Boya'),
     ('',''),('OTOMATİK SAYFALAR',''),
     ('Özet','Ay ay gelir, gider, kasa ve sayım farkı.'),
     ('Yıllık Çıktı','A4 yatay, tek sayfa. Yılı seçin, Ctrl+P ile yazdırın.'),
     ('Aylık Çıktı','A4 dikey, tek sayfa. Panoya asılacak aylık bildirim. Ayı seçin, Ctrl+P ile yazdırın.'),
     ('Aidat Tablosu','Hangi daire hangi ayı ödemiş. ✓ ödendi, rakam kalan borçtur.')]
    for i,(a,t) in enumerate(sat,4):
        b.cell(i,1,a).font=Font(name=F,size=11,bold=True,color=MAVI if a.isupper() else '1B2333'); b.cell(i,2,t).font=Font(name=F,size=11,color='1B2333')
        b.cell(i,2).alignment=Alignment(wrap_text=True,vertical='top'); b.cell(i,1).alignment=Alignment(vertical='top')
        if a=='Sarı hücreler': b.cell(i,1).fill=PatternFill('solid',fgColor=GIRIS)
    ws=wb.create_sheet('Ayarlar'); baslik(ws,'Ayarlar','Apartmanın genel bilgileri.',0)
    for i,(t,w) in enumerate([('Ayar',36),('Değer',38),('Not',84)],1): hucre_baslik(ws.cell(HR,i),t); ws.column_dimensions[L(i)].width=w
    for i,a in enumerate(S['ayarlar']['alanlar']):
        r=R0+i; ws.cell(r,1,a[1]).font=Font(name=F,size=10,bold=True); c=ws.cell(r,2)
        c.value=a[3] if a[3]!='' else None; c.number_format=FMT[a[2]]; c.fill=PatternFill('solid',fgColor=GIRIS); c.font=Font(name=F,size=10,color='0000FF'); c.alignment=Alignment(horizontal='left')
        ws.cell(r,3,a[4]).font=Font(name=F,size=9,color='5B6478')
        for j in (1,2,3): ws.cell(r,j).border=kutu
        if a[2]=='secim':
            v=DataValidation(type='list',formula1='"'+','.join(a[5])+'"'); ws.add_data_validation(v); v.add(f'B{r}')
    ws.freeze_panes='A5'
    W={k:sayfa_kur(wb,k) for k in S['sayfalar']}
    if ornek: doldur(ws,W)
    # Kasa Sayımı formülleri
    w=W['sayim']
    for i,t in enumerate(['Defterde Nakit','Defterde Banka','Fark (Nakit)','Fark (Banka)'],5): hucre_baslik(w.cell(HR,i),t); w.column_dimensions[L(i)].width=16
    for r in range(R0,R0+120):
        son=f'EDATE(DATE(YEAR($A{r}),MONTH($A{r}),1),1)'
        fx(w.cell(r,5),f'=IF($A{r}="","",{kasa("Nakit",son)})'); fx(w.cell(r,6),f'=IF($A{r}="","",{kasa("Banka",son)})')
        fx(w.cell(r,7),f'=IF(OR($A{r}="",$B{r}=""),"",ROUND($B{r}-$E{r},2))'); fx(w.cell(r,8),f'=IF(OR($A{r}="",$C{r}=""),"",ROUND($C{r}-$F{r},2))')
    w.conditional_formatting.add(f'G{R0}:H{R0+119}',FormulaRule(formula=[f'AND(G{R0}<>"",G{R0}<>0)'],fill=PatternFill('solid',bgColor='FBDAD5'),font=Font(color='A32A1B',bold=True)))
    # Bütçe
    w=W['butce']
    for i,(t,x) in enumerate([('Gerçekleşen',16),('Kalan',16),('Artış %',11)],6): hucre_baslik(w.cell(HR,i),t); w.column_dimensions[L(i)].width=x
    for r in range(R0,R0+120):
        g=lambda a:rng('giderler',a)
        fx(w.cell(r,6),f'=IF($A{r}="","",SUMIFS({g("tutar")},{g("kategori")},$B{r},{g("tarih")},">="&DATE($A{r},1,1),{g("tarih")},"<"&DATE($A{r}+1,1,1)))')
        fx(w.cell(r,7),f'=IF($A{r}="","",$C{r}-$F{r})'); fx(w.cell(r,8),f'=IF(OR($D{r}="",$D{r}=0),"",$C{r}/$D{r}-1)','0.0%')
    w=W['bakim']; hucre_baslik(w.cell(HR,7),'Sonraki Tarih'); w.column_dimensions['G'].width=14
    for r in range(R0,R0+120): fx(w.cell(r,7),f'=IF(OR($B{r}="",$C{r}=""),"",EDATE($B{r},$C{r}))',TARIH)
    w.conditional_formatting.add(f'G{R0}:G{R0+119}',FormulaRule(formula=[f'AND(G{R0}<>"",G{R0}<TODAY())'],fill=PatternFill('solid',bgColor='FBDAD5')))
    # Özet
    o=wb.create_sheet('Özet',1); baslik(o,'Özet','Yılı, Yıllık Çıktı sayfasındaki sarı hücreden (Q2) değiştirin.',0)
    o['A3']='Yıl'; o['A3'].font=Font(name=F,size=11,bold=True); o['B3']="='Yıllık Çıktı'!$Q$2"; o['B3'].font=Font(name=F,size=11,bold=True); o['B3'].border=kutu; o['B3'].number_format='0'
    bas=['Ay','Ay Başı Kasa','Aidat Tahsilatı','Diğer Gelir','Ödenen Gider','Net','Ay Sonu Kasa','Tahakkuk (Borç)','Sayım Farkı']
    for i,t in enumerate(bas,1): hucre_baslik(o.cell(HR,i),t); o.column_dimensions[L(i)].width=17
    aylar='Ocak Şubat Mart Nisan Mayıs Haziran Temmuz Ağustos Eylül Ekim Kasım Aralık'.split()
    T,G,X,B=[lambda a,k=k:rng(k,a) for k in('tahsilat','gelirler','giderler','borclar')]
    for m,ad in enumerate(aylar,1):
        r=HR+m; b0=f'DATE($B$3,{m},1)'; b1=f'DATE($B$3,{m}+1,1)'
        c=o.cell(r,1,ad); c.font=Font(name=F,size=10,bold=True); c.border=kutu
        ara=lambda rr:f'{rr},">="&{b0},{rr},"<"&{b1}'
        fx(o.cell(r,2),f'={kasa("Nakit",b0)}+{kasa("Banka",b0)}')
        fx(o.cell(r,3),f'=SUMIFS({T("tutar")},{T("yol")},"<>Mahsup",{ara(T("tarih"))})')
        fx(o.cell(r,4),f'=SUMIFS({G("tutar")},{ara(G("tarih"))})')
        fx(o.cell(r,5),f'=SUMIFS({X("tutar")},{X("yol")},"<>Veresiye",{ara(X("odeme"))})+SUMIFS({X("tutar")},{X("yol")},"<>Veresiye",{X("odeme")},"=",{ara(X("tarih"))})')
        fx(o.cell(r,6),f'=C{r}+D{r}-E{r}'); fx(o.cell(r,7),f'=B{r}+F{r}',bold=True)
        fx(o.cell(r,8),f'=SUMIFS({B("tutar")},{B("daire")},"<>TÜMÜ",{ara(B("tarih"))})+SUMIFS({B("tutar")},{B("daire")},"TÜMÜ",{ara(B("tarih"))})*COUNTA({rng("daireler","daire")})')
        sy="'Kasa Sayımı'!"
        fx(o.cell(r,9),f'=SUMIFS({sy}$G${R0}:$G${R0+119},{sy}$A${R0}:$A${R0+119},">="&{b0},{sy}$A${R0}:$A${R0+119},"<"&{b1})+SUMIFS({sy}$H${R0}:$H${R0+119},{sy}$A${R0}:$A${R0+119},">="&{b0},{sy}$A${R0}:$A${R0+119},"<"&{b1})')
    r=HR+13; c=o.cell(r,1,'Yıl toplamı'); c.font=Font(name=F,size=10,bold=True); c.border=kutu
    for j in (3,4,5,6,8): fx(o.cell(r,j),f'=SUM({L(j)}{R0}:{L(j)}{R0+11})',bold=True)
    for j in range(1,10): o.cell(r,j).fill=PatternFill('solid',fgColor=ACIK); o.cell(r,j).border=kutu
    o.conditional_formatting.add(f'I{R0}:I{R0+11}',CellIsRule(operator='notEqual',formula=['0'],fill=PatternFill('solid',bgColor='FBDAD5')))
    yarin='TODAY()+1'
    simdi=[('Bugünkü nakit kasa',f'={kasa("Nakit",yarin)}'),('Bugünkü banka',f'={kasa("Banka",yarin)}'),
      ('Dairelerin toplam borcu',"=SUMIF('Aidat Tablosu'!$P$5:$P$204,\">0\")"),
      ('Veresiye borcumuz',f'=SUMIFS({X("tutar")},{X("yol")},"Veresiye")')]
    for i,(t,f) in enumerate(simdi):
        c=o.cell(20+i,1,t); c.font=Font(name=F,size=10,bold=True); o.merge_cells(start_row=20+i,start_column=1,end_row=20+i,end_column=2); fx(o.cell(20+i,3),f,bold=True)
    ch=BarChart(); ch.type='col'; ch.title='Aylık gelir ve gider'; ch.height=8.5; ch.width=26; ch.roundedCorners=False
    ch.add_data(Reference(o,min_col=3,min_row=HR,max_row=HR+12),titles_from_data=True); ch.add_data(Reference(o,min_col=5,min_row=HR,max_row=HR+12),titles_from_data=True)
    ch.set_categories(Reference(o,min_col=1,min_row=R0,max_row=HR+12)); ch.series[0].graphicalProperties.solidFill='1F8F63'; ch.series[1].graphicalProperties.solidFill='D9822B'
    ch.x_axis.delete=False; ch.y_axis.delete=False; ch.title.overlay=False; ch.legend.overlay=False; ch.legend.position='b'; ch.y_axis.numFmt='#,##0'; o.add_chart(ch,'A26')
    # Aidat Tablosu
    t=wb.create_sheet('Aidat Tablosu',2); baslik(t,'Aidat Tablosu','✓ ödendi. Rakam, o ayın kalan borcudur. Yılı Yıllık Çıktı sayfasından seçin. Ödemeler en eski borçtan düşülür.',0)
    for i,(h,x) in enumerate([('Daire',9),('Ad',24)]+[(a,11) for a in aylar]+[('Önceki Yıllardan',15),('Toplam Borç',15)],1): hucre_baslik(t.cell(HR,i),h); t.column_dimensions[L(i)].width=x
    Dn="Daireler!"
    TIK='#,##0.00;-#,##0.00;"✓"'
    for i in range(200):
        r=R0+i; no=f'$A{r}'
        fx(t.cell(r,1),f'=IF({Dn}A{r}="","",{Dn}A{r}&"")','@',True); t.cell(r,1).alignment=Alignment(horizontal='left')
        fx(t.cell(r,2),f'=IF({no}="","",IF({Dn}D{r}<>"",{Dn}D{r},{Dn}B{r}&""))','@'); t.cell(r,2).alignment=Alignment(horizontal='left')
        cum=lambda son:f'({Dn}$H{r}+SUMIFS({B("tutar")},{B("daire")},{no},{B("tarih")},"<"&{son})+SUMIFS({B("tutar")},{B("daire")},"TÜMÜ",{B("tarih")},"<"&{son}))'
        paid=f'SUMIFS({T("tutar")},{T("daire")},{no})'
        for m in range(1,13):
            b0=f'DATE(Özet!$B$3,{m},1)'; b1=f'DATE(Özet!$B$3,{m}+1,1)'
            ay=f'(SUMIFS({B("tutar")},{B("daire")},{no},{B("tarih")},">="&{b0},{B("tarih")},"<"&{b1})+SUMIFS({B("tutar")},{B("daire")},"TÜMÜ",{B("tarih")},">="&{b0},{B("tarih")},"<"&{b1}))'
            fx(t.cell(r,2+m),f'=IF({no}="","",IF({ay}=0,"",MAX(0,MIN({ay},ROUND({cum(b1)}-{paid},2)))))',TIK); t.cell(r,2+m).alignment=Alignment(horizontal='center')
        fx(t.cell(r,15),f'=IF({no}="","",MAX(0,ROUND({cum("DATE(Özet!$B$3,1,1)")}-{paid},2)))')
        fx(t.cell(r,16),f'=IF({no}="","",ROUND({cum("DATE(2200,1,1)")}-{paid},2))',bold=True)
    t.conditional_formatting.add('C5:N204',FormulaRule(formula=['AND(C5<>"",C5=0)'],fill=PatternFill('solid',bgColor='D9F2E5'),font=Font(color='14734D',bold=True)))
    t.conditional_formatting.add('C5:N204',FormulaRule(formula=['AND(C5<>"",C5>0)'],fill=PatternFill('solid',bgColor='FBDAD5'),font=Font(color='A32A1B')))
    t.freeze_panes='C5'; t.page_setup.orientation='landscape'; t.page_setup.fitToWidth=1; t.page_setup.fitToHeight=0; t.sheet_properties.pageSetUpPr.fitToPage=True
    kalem=['Temizlik','Elektrik','Asansör','Doğalgaz / Yakıt','Bakım Onarım','Sigorta'] if ornek else ['Bahçe Suyu','Asansör Bakım','Asansör Elektrik','Asansör Telefon','Bina Aydınlatma','Temizlik','Masraf']
    fatura_sayfasi(wb,kalem,aylar); yillik_cikti(wb,len(kalem),10 if ornek else n_daire,aylar); aylik_cikti(wb,len(kalem),10 if ornek else n_daire,aylar)
    t.print_area=f'A1:P{HR+(10 if ornek else n_daire)}'; wb['Fatura Tablosu'].print_area='A1:N27'
    for x in wb: x.page_setup.paperSize=9
    renk={'Yıllık Çıktı':'E5533A','Aylık Çıktı':'E5533A','Fatura Tablosu':'1F8F63','Başla':MAVI,'Özet':'1F8F63','Aidat Tablosu':'1F8F63'}
    for x in (b,o):
        x.page_setup.orientation='landscape'; x.page_setup.fitToWidth=1; x.page_setup.fitToHeight=0; x.sheet_properties.pageSetUpPr=PageSetupProperties(fitToPage=True)
    for s in wb: s.sheet_properties.tabColor=renk.get(s.title,'F5B324')
    return wb

def fatura_sayfasi(wb,kalem,aylar):
    """Kalem x ay tablosu; Giderler sayfasından kendiliğinden dolar."""
    f=wb.create_sheet('Fatura Tablosu',3); baslik(f,'Fatura Tablosu','Giderler sayfasına yazdıklarınız burada ay ay toplanır. Yılı Yıllık Çıktı sayfasından seçin. Yeni kalemi sarı sütuna ekleyin.',0)
    for i,h in enumerate(['Gider Kalemi']+aylar+['Yıl Toplamı'],1): hucre_baslik(f.cell(HR,i),h); f.column_dimensions[L(i)].width=24 if i==1 else 12.5
    g=lambda a:rng('giderler',a); n=18; son=R0+n-1
    ara=lambda m:f'{g("tarih")},">="&DATE(Özet!$B$3,{m},1),{g("tarih")},"<"&DATE(Özet!$B$3,{m}+1,1)'
    for i in range(n):
        r=R0+i; c=f.cell(r,1,kalem[i] if i<len(kalem) else None); c.font=Font(name=F,size=10,color='0000FF'); c.fill=PatternFill('solid',fgColor=GIRIS); c.border=kutu
        for m in range(1,13): fx(f.cell(r,m+1),f'=IF($A{r}="","",SUMIFS({g("tutar")},{g("kategori")},$A{r},{ara(m)}))')
        fx(f.cell(r,14),f'=IF($A{r}="","",SUM(B{r}:M{r}))')
    et=['Diğer','Toplam Tutar','Daire Başı Düşen','Yazılan Aidat (daire başı)','Aidata katılmayan gider']; B=lambda a:rng('borclar',a); dn=f'COUNTA({rng("daireler","daire")})'
    har=lambda m:(f'SUMPRODUCT(({g("tarih")}>=DATE(Özet!$B$3,{m},1))*({g("tarih")}<DATE(Özet!$B$3,{m}+1,1))*({g("kategori")}<>"")'
      f'*ISNUMBER(SEARCH(","&{g("kategori")}&",",","&SUBSTITUTE({ayar("aidatHaric")},", ",",")&",")),{g("tutar")})')
    for k,t in enumerate(et):
        r=son+1+k; c=f.cell(r,1,t); c.font=Font(name=F,size=10,bold=True); c.border=kutu
        for m in range(1,13):
            x=L(m+1); ba=f'{B("tarih")},">="&DATE(Özet!$B$3,{m},1),{B("tarih")},"<"&DATE(Özet!$B$3,{m}+1,1)'
            fx(f.cell(r,m+1),[f'={x}{son+2}-SUM({x}{R0}:{x}{son})',f'=SUMIFS({g("tutar")},{ara(m)})-{x}{son+5}',f'=IF({dn}=0,0,ROUND({x}{son+2}/{dn},2))',
              f'=IF({dn}=0,0,SUMIFS({B("tutar")},{B("tur")},"Aidat",{B("daire")},"TÜMÜ",{ba})+SUMIFS({B("tutar")},{B("tur")},"Aidat",{B("daire")},"<>TÜMÜ",{ba})/{dn})','='+har(m)][k],bold=k>0)
        fx(f.cell(r,14),f'=SUM(B{r}:M{r})',bold=True)
        for j in range(1,15):
            if k==1: f.cell(r,j).fill=PatternFill('solid',fgColor='FFE34D')
            if k==2: f.cell(r,j).fill=PatternFill('solid',fgColor='E5533A'); f.cell(r,j).font=Font(name=F,size=10,bold=True,color='FFFFFF')
    f.freeze_panes='B5'; f.page_setup.orientation='landscape'; f.page_setup.fitToWidth=1; f.page_setup.fitToHeight=0; f.sheet_properties.pageSetUpPr=PageSetupProperties(fitToPage=True)

def _blok(ws,r,c,v,fmt=None,kalin=False,renk=None,yazi='1B2333',hiza='right',boy=10):
    x=ws.cell(r,c,v); x.font=Font(name=F,size=boy,bold=kalin,color=yazi); x.border=kutu; x.alignment=Alignment(horizontal=hiza,vertical='center',shrink_to_fit=True)
    if fmt: x.number_format=fmt
    if renk: x.fill=PatternFill('solid',fgColor=renk)
    return x
def _sayfa(ws,yon,alan):
    ws.sheet_view.showGridLines=False; ws.page_setup.orientation=yon; ws.page_setup.paperSize=9; ws.page_setup.fitToWidth=1; ws.page_setup.fitToHeight=1; ws.sheet_properties.pageSetUpPr=PageSetupProperties(fitToPage=True)
    ws.print_area=alan; ws.print_options.horizontalCentered=True; m=ws.page_margins; m.left=m.right=.4; m.top=.5; m.bottom=.6; m.header=m.footer=.3
    ws.oddFooter.left.text='Yazdırma: &D'; ws.oddFooter.right.text='Sayfa &P / &N'
SY='#,##0.00;-#,##0.00;""'; TK='#,##0.00;-#,##0.00;"✓"'
def yillik_cikti(wb,nk,nd,aylar):
    w=wb.create_sheet('Yıllık Çıktı',1); FT="'Fatura Tablosu'!"; AT="'Aidat Tablosu'!"
    w.column_dimensions['A'].width=27
    for j in range(2,15): w.column_dimensions[L(j)].width=11.5
    w.column_dimensions['O'].width=3; w.column_dimensions['P'].width=12
    w['P2']='Yıl seçin'; w['P2'].font=Font(name=F,size=11,bold=True); q=w['Q2']; q.value='=YEAR(TODAY())'; q.fill=PatternFill('solid',fgColor=GIRIS); q.font=Font(name=F,size=14,bold=True,color='0000FF'); q.border=kutu; q.number_format='0'
    w['P3']='Sonra Ctrl+P. Yalnız soldaki tablo, A4 yatay basılır.'; w['P3'].font=Font(name=F,size=9,color='5B6478')
    v=DataValidation(type='list',formula1='"'+','.join(str(y) for y in range(2020,2041))+'"'); w.add_data_validation(v); v.add('Q2')
    w.merge_cells('A1:N1'); w['A1']=f'={ayar("ad")}&""'; w['A1'].font=Font(name=F,size=18,bold=True,color=MAVI); w['A1'].alignment=Alignment(horizontal='center')
    w.merge_cells('A2:N2'); w['A2']='=$Q$2&" yılı gider ve aidat çizelgesi"'; w['A2'].font=Font(name=F,size=12,color='5B6478'); w['A2'].alignment=Alignment(horizontal='center'); w.row_dimensions[1].height=28; w.row_dimensions[2].height=20
    def bas(r,son): 
        for j,h in enumerate(['Gider Kalemi' if son=='Yıl Toplamı' else 'Daire']+aylar+[son],1): hucre_baslik(w.cell(r,j),h)
        w.row_dimensions[r].height=22
    bas(4,'Yıl Toplamı'); r=5
    for i in range(nk):
        _blok(w,r,1,f'={FT}A{5+i}&""',hiza='left',kalin=True)
        for j in range(2,15): _blok(w,r,j,f'={FT}{L(j)}{5+i}',SY)
        w.row_dimensions[r].height=19; r+=1
    ilk=r-nk
    _blok(w,r,1,'Diğer',hiza='left',kalin=True)
    for j in range(2,15): _blok(w,r,j,f'={L(j)}{r+1}-SUM({L(j)}{ilk}:{L(j)}{r-1})',SY)
    r+=1
    for t,sr,renk,yz in [('Toplam Tutar',24,'FFE34D','1B2333'),('Daire Başı Düşen Tutar',25,'E5533A','FFFFFF'),('İstenen Aidat (daire başı)',26,None,'1B2333'),('Yıllık / özel gider',27,'EEF1F7','1B2333')]:
        _blok(w,r,1,t,hiza='left',kalin=True,renk=renk,yazi=yz)
        for j in range(2,15): _blok(w,r,j,f'={FT}{L(j)}{sr}',SY,True,renk,yz)
        w.row_dimensions[r].height=20; r+=1
    r+=1; bas(r,'Toplam Borç'); r+=1; d0=r
    for i in range(nd):
        a=5+i; _blok(w,r,1,f'=IF({AT}$A{a}="","",{AT}$A{a}&IF({AT}$B{a}="",""," - "&{AT}$B{a}))',hiza='left',kalin=True)
        for j in range(2,14): _blok(w,r,j,f'={AT}{L(j+1)}{a}',TK,hiza='center')
        _blok(w,r,14,f'={AT}P{a}','#,##0.00;-#,##0.00;"-"',True); w.row_dimensions[r].height=20; r+=1
    w.conditional_formatting.add(f'B{d0}:M{r-1}',FormulaRule(formula=[f'AND(B{d0}<>"",B{d0}=0)'],fill=PatternFill('solid',bgColor='D9F2E5'),font=Font(color='14734D',bold=True)))
    w.conditional_formatting.add(f'B{d0}:M{r-1}',FormulaRule(formula=[f'AND(B{d0}<>"",B{d0}>0)'],fill=PatternFill('solid',bgColor='FBDAD5'),font=Font(color='A32A1B')))
    w.cell(r,1,'✓ ödendi. Rakam, o aydan kalan borçtur (TL). Boş hücre: o ay borç yazılmadı.').font=Font(name=F,size=9,color='5B6478'); r+=2
    w.cell(r,11,f'="Yönetici: "&{ayar("yonetici")}').font=Font(name=F,size=10); w.cell(r+1,11,'İmza:').font=Font(name=F,size=10)
    _sayfa(w,'landscape',f'A1:N{r+2}'); w.freeze_panes='B5'
def aylik_cikti(wb,nk,nd,aylar):
    w=wb.create_sheet('Aylık Çıktı',2); FT="'Fatura Tablosu'!"; AT="'Aidat Tablosu'!"
    for c,g in zip('ABCDEFG',(34,20,20,20,3,20,16)): w.column_dimensions[c].width=g
    for a,t in (('F2','Ay seçin'),('F3','Borçlar yazsın mı?')): w[a]=t; w[a].font=Font(name=F,size=11,bold=True)
    w['G2']='=INDEX({"'+'","'.join(aylar)+'"},MONTH(TODAY()))'; w['G3']='Hayır'
    for a,l in (('G2',','.join(aylar)),('G3','Evet,Hayır')):
        w[a].fill=PatternFill('solid',fgColor=GIRIS); w[a].font=Font(name=F,size=12,bold=True,color='0000FF'); w[a].border=kutu; v=DataValidation(type='list',formula1=f'"{l}"'); w.add_data_validation(v); v.add(a)
    w['F4']='Yıl, Yıllık Çıktı sayfasından gelir.'; w['F4'].font=Font(name=F,size=9,color='5B6478'); w['F5']='Sonra Ctrl+P. A4 dikey basılır.'; w['F5'].font=Font(name=F,size=9,color='5B6478')
    m='MATCH($G$2,{"'+'","'.join(aylar)+'"},0)'; al=lambda s,r0:f"INDEX({s}${'B' if s==FT else 'C'}{r0}:${'M' if s==FT else 'N'}{r0},{m})"
    for a,t,b in (('A1',f'={ayar("ad")}&""',20),('A2',"=$G$2&\" \"&'Yıllık Çıktı'!$Q$2&\" aidat bildirimi\"",14)): w.merge_cells(f'{a}:D{a[1]}'); w[a]=t; w[a].font=Font(name=F,size=b,bold=b==20,color=MAVI if b==20 else '5B6478'); w[a].alignment=Alignment(horizontal='center',vertical='center')
    w.row_dimensions[1].height=32; w.row_dimensions[2].height=24
    def sat(r,t,f,renk=None,yz='1B2333',boy=12):
        w.merge_cells(start_row=r,start_column=1,end_row=r,end_column=2); w.merge_cells(start_row=r,start_column=3,end_row=r,end_column=4)
        _blok(w,r,1,t,hiza='left',kalin=bool(renk),renk=renk,yazi=yz,boy=boy); _blok(w,r,2,None,renk=renk); _blok(w,r,3,f,'#,##0.00 "TL";-#,##0.00 "TL";"-"',bool(renk),renk,yz,boy=boy); _blok(w,r,4,None,renk=renk); w.row_dimensions[r].height=24
    sat(4,'Gider kalemi','Tutar',MAVI,'FFFFFF'); r=5
    for i in range(nk): sat(r,f'={FT}A{5+i}&""',f'={al(FT,5+i)}'); r+=1
    sat(r,'Diğer',f'=C{r+1}-SUM(C5:C{r-1})'); r+=1
    sat(r,'Toplam tutar',f'={al(FT,24)}','FFE34D'); r+=1
    sat(r,f'="Daire sayısı: "&COUNTA({rng("daireler","daire")})&". Daire başı düşen tutar"',f'={al(FT,25)}'); r+=1
    sat(r,'ÖDENECEK AİDAT (daire başı)',f'=IF({al(FT,26)}=0,{al(FT,25)},{al(FT,26)})','E5533A','FFFFFF',14); w.row_dimensions[r].height=32; r+=2
    for a,k in (('IBAN','iban'),('Hesap adı','alici'),('Yönetici','yonetici')):
        w.cell(r,1,f'=IF({ayar(k)}="","","{a}: "&{ayar(k)})').font=Font(name=F,size=11); r+=1
    r+=1; g='$G$3="Evet"'
    for j,h in enumerate(['Daire','Bu ayın aidatı','Bu aydan kalan','Toplam borç'],1):
        _blok(w,r,j,f'=IF({g},"{h}","")',kalin=True,hiza='center')
    b0=r; r+=1
    for i in range(nd):
        a=5+i; _blok(w,r,1,f'=IF(AND({g},{AT}$A{a}<>""),{AT}$A{a}&" - "&{AT}$B{a},"")',hiza='left')
        _blok(w,r,2,f'=IF(AND({g},{AT}$A{a}<>""),{al(FT,26)},"")',SY); _blok(w,r,3,f'=IF(AND({g},{AT}$A{a}<>""),{al(AT,a)},"")',TK); _blok(w,r,4,f'=IF(AND({g},{AT}$A{a}<>""),{AT}P{a},"")',TK,True); r+=1
    for rr in range(b0,r):
        for j in range(1,5): w.cell(rr,j).border=Border()
    w.conditional_formatting.add(f'A{b0}:D{r-1}',FormulaRule(formula=[f'AND({g},$A{b0}<>"")'],border=Border(ince,ince,ince,ince)))
    _sayfa(w,'portrait',f'A1:D{r}')

def doldur(ay,W):
    random.seed(7); d=dt.date
    deg=dict(ad='Çınar Apartmanı (örnek)',adres='Örnek Mah. Çınar Sok. No: 14',yonetici='Selin Aksoy',yoneticiTel='0500 000 00 00',iban='TR00 0000 0000 0000 0000 0000 00',alici='Çınar Apt. Yönetimi',baslangic=d(2026,1,1),devirNakit=3200,devirBanka=18450,projeOnay=d(2026,1,18),aidatYontemi='Sabit tutar')
    for k,v in deg.items(): ay.cell(R0+AY.index(k),2).value=v
    def yaz(k,rows):
        for i,row in enumerate(rows):
            for j,v in enumerate(row,1): W[k].cell(R0+i,j).value=v if v!='' else None
    ad=['Nermin Koçak','Tolga Erden','Ayla Sönmez','Kadir Bulut','Filiz Aras','Orhan Tekin','Derya Uslu','Hakkı Şen','Pelin Gür','Mert Yalın']
    kira={2:'Ece Duman',5:'Burak Ilgaz',8:'Sevgi Oral'}
    yaz('daireler',[[str(i+1),ad[i],f'0500 000 00 {i+1:02}',kira.get(i+1,''),f'0500 000 01 {i+1:02}' if i+1 in kira else '',1500,[90,100,100,110,100,100,100,100,100,100][i],{4:1250,9:-300}.get(i+1,0),f'{random.randint(100000,999999)}'] for i in range(10)])
    AYL='Ocak Şubat Mart Nisan Mayıs Haziran Temmuz Ağustos Eylül Ekim Kasım Aralık'.split()
    br=[]
    for m in range(1,13):
        br.append([d(2026,m,1),'TÜMÜ','Aidat',1500,d(2026,m,10),f'{AYL[m-1]} 2026 aidatı'])
        if m==6: br.append([d(2026,6,1),'TÜMÜ','Ek Bütçe',900,d(2026,6,30),'Çatı onarımı (12.05.2026 kurul kararı)'])
    yaz('borclar',br)
    od=[]
    for m in range(1,13):
        for n in range(1,11):
            t=1500+(900 if m==6 else 0)
            if n==4 and m in(9,10,11,12): continue
            if n==7 and m in(11,12): continue
            if n==7 and m==10: t=800
            if m==12 and n in(2,5,10): continue
            if n==4 and m==1: t+=1250
            od.append([d(2026,m,random.randint(2,9) if n!=6 else 22),str(n),t,'Nakit' if n in(1,3,8) else 'Banka',AYL[m-1]+' ödemesi'])
    od.sort(key=lambda x:x[0]); yaz('tahsilat',[[x[0],x[1],x[2],x[3],f'2026-{i:04}',x[4]] for i,x in enumerate(od,1)])
    gd=[]
    for m in range(1,13):
        if m<12 or True: gd+= [[d(2026,m,5),'Temizlik','Pırıl Temizlik',4200,'Nakit','','','','Aylık merdiven temizliği'],[d(2026,m,14),'Elektrik','Ortak alan elektriği',1150+random.randint(0,40)*10,'Banka','','','',''],[d(2026,m,18),'Asansör','Yükseliş Asansör',2600,'Banka','','','','Aylık bakım']]
        if m in(1,2,3,11,12): gd.append([d(2026,m,20),'Doğalgaz / Yakıt','Doğalgaz dağıtım',3100+random.randint(0,60)*10,'Banka','','','','Ortak kazan'])
    gd+=[[d(2026,6,16),'Bakım Onarım','Ustaoğlu Çatı',8700,'Banka','','','','Çatı onarımı'],[d(2026,3,9),'Sigorta','Örnek Sigorta',6400,'Banka','','','','Ortak alan sigortası'],[d(2026,9,11),'Bakım Onarım','Yıldız Nalbur',1850,'Nakit',d(2026,10,11),d(2026,10,9),'','Musluk ve boya, veresiye alındı'],[d(2026,12,3),'Bakım Onarım','Yıldız Nalbur',2400,'Veresiye',d(2027,1,3),'','','Giriş boyası'],[d(2026,11,28),'Elektrik','Işık Elektrik',1350,'Veresiye',d(2026,12,20),'','','Sensörlü lamba, 3 adet']]
    gd.sort(key=lambda x:x[0]); yaz('giderler',gd)
    yaz('gelirler',[[d(2026,m,3),'Çatı baz istasyonu kirası',2500,'Banka',''] for m in range(1,13)])
    tr=[[d(2026,m,25),'Nakit > Banka',500,'Kasa fazlası bankaya'] for m in (4,8)]; yaz('transfer',tr)
    # sayım: Ağustos'tan itibaren 450 TL eksik (örnek hata)
    n0,ba=3200,18450; sy=[]
    for m in range(1,12):
        for x in od:
            if x[0].month==m: n0+=x[2]*(x[3]=='Nakit'); ba+=x[2]*(x[3]=='Banka')
        for g in gd:
            p=g[6] or g[0]
            if g[4]!='Veresiye' and p.month==m: n0-=g[3]*(g[4]=='Nakit'); ba-=g[3]*(g[4]=='Banka')
        ba+=2500
        for t in tr:
            if t[0].month==m: n0-=t[2]; ba+=t[2]
        sy.append([d(2026,m,28),n0-(450 if m>=8 else 0),ba,''])
    yaz('sayim',sy)
    yaz('butce',[[2026,k,t,o,''] for k,t,o in [('Temizlik',50400,40200),('Elektrik',16500,13000),('Asansör',31200,25000),('Doğalgaz / Yakıt',18000,14500),('Bakım Onarım',15000,12000),('Sigorta',6400,5100)]]
        +[[2027,k,t,o,''] for k,t,o in [('Temizlik',62000,50400),('Elektrik',20000,16500),('Asansör',38400,31200),('Doğalgaz / Yakıt',22000,18000),('Bakım Onarım',18000,15000),('Sigorta',8000,6400)]])
    yaz('duyurular',[[d(2026,12,21),'Genel kurul 17 Ocak Cumartesi','2027 işletme projesini görüşmek için saat 14.00\'te girişte toplanıyoruz. Taslak bütçe uygulamada.','Evet'],[d(2026,12,3),'Giriş katı boyandı','Boya kokusu için kapıyı gün içinde açık tutabiliriz.','Hayır']])
    yaz('talepler',[[d(2026,12,19),'7','3. kat lambası yanmıyor','Merdiven sahanlığındaki sensörlü lamba iki gündür çalışmıyor.','İşlemde','Işık Elektrik cuma günü bakacak.'],[d(2026,12,22),'2','Otopark kapısı ses yapıyor','','Yeni','']])
    yaz('bakim',[['Asansör yıllık muayene',d(2026,2,10),12,'Muayene kuruluşu','',''],['Yangın tüpü kontrolü',d(2025,12,1),12,'Güven Yangın','0500 000 02 01',''],['Su deposu temizliği',d(2026,8,14),6,'Temiz Depo','0500 000 02 02',''],['Ortak alan sigortası',d(2026,3,9),12,'Örnek Sigorta','','']])

if __name__=='__main__':
    nd=int(sys.argv[sys.argv.index('--daire')+1]) if '--daire' in sys.argv else 12
    kur('--ornek' in sys.argv,nd).save(sys.argv[1])
