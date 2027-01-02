extends RefCounted
const ROWS="""
镜头与画面|鏡頭與畫面|Camera & display|カメラと映像|카메라 및 화면|Cámara y pantalla
抗锯齿|抗鋸齒|Anti-aliasing|アンチエイリアス|안티앨리어싱|Antialiasing
自动|自動|Auto|自動|자동|Automático
时域 · TAA|時域 · TAA|Temporal · TAA|時間軸 · TAA|시간축 · TAA|Temporal · TAA
清晰 · 2× MSAA + FXAA|清晰 · 2× MSAA + FXAA|Crisp · 2× MSAA + FXAA|鮮明 · 2× MSAA + FXAA|선명하게 · 2× MSAA + FXAA|Nítido · 2× MSAA + FXAA
轻量 · FXAA|輕量 · FXAA|Light · FXAA|軽量 · FXAA|가볍게 · FXAA|Ligero · FXAA
自动随画质切换，流畅使用 FXAA，其余使用 SMAA。|自動隨畫質切換，流暢使用 FXAA，其餘使用 SMAA。|Auto uses FXAA on the lowest quality setting and SMAA on the others.|自動では最低画質に FXAA、その他に SMAA を使います。|자동은 최저 화질에 FXAA, 나머지에 SMAA를 적용합니다.|Auto usa FXAA en la calidad más baja y SMAA en el resto.
房间已就绪|房間已就緒|Room ready|部屋の準備ができました|방이 준비되었습니다|Sala lista
点击或按任意键进入|點擊或按任意鍵進入|Click or press any key to enter|クリックまたはキーを押して入室|클릭하거나 아무 키나 눌러 입장|Haz clic o pulsa una tecla para entrar
转动时细线闪烁可选时域，游鱼有拖影可换清晰。|轉動時細線閃爍可選時域，游魚有殘影可換清晰。|Try Temporal for shimmer when turning, or Crisp if fish leave trails.|旋回時のちらつきには時間軸、魚の残像には鮮明をお試しください。|회전 시 깜빡이면 시간축, 물고기 잔상이 보이면 선명하게를 선택하세요.|Prueba Temporal si hay parpadeos al girar o Nítido si los peces dejan estelas.
转向平滑|轉向平滑|Look smoothing|視点の滑らかさ|시점 보정|Suavizado de giro
直接响应|直接回應|Direct|即時|즉시|Directo
轻柔|輕柔|Light|軽め|약하게|Suave
舒缓|舒緩|Smooth|なめらか|부드럽게|Gradual
转向灵敏度|轉向靈敏度|Look sensitivity|視点の感度|시점 감도|Sensibilidad de giro
步行晃动|步行晃動|Head bob|歩行時の揺れ|걸을 때 흔들림|Balanceo al andar
将晃动调至 0% 可保持视线平稳。|將晃動調至 0% 可保持視線平穩。|Set head bob to 0% for a steady view.|揺れを 0% にすると歩行時の視点が安定します。|흔들림을 0%로 설정하면 걸을 때 시점이 고정됩니다.|Ajusta el balanceo al 0% para estabilizar la vista.
水族之家|水族之家|Aquarium room|アクアリウム|수족관|Sala de acuarios
草缸手册|草缸手冊|Tank guide|水槽ガイド|수조 안내|Guía del acuario
日常养护|日常養護|Daily care|お世話|일상 관리|Cuidados
观赏与探索|觀賞與探索|Observe & explore|鑑賞と探索|감상과 탐험|Observación y exploración
收藏与配置|收藏與配置|Collection & settings|コレクションと設定|수집 및 설정|Colección y ajustes
空间|空間|Spaces|スペース|공간|Espacios
房间|房間|Room|部屋|방|Sala
主缸快捷入口|主缸快捷入口|Main tank shortcuts|メイン水槽へ|메인 수조 바로가기|Accesos al acuario
选缸观赏|選缸觀賞|Choose a tank|水槽を選択|수조 선택|Elegir acuario
房间装潢|房間裝潢|Décor|内装|인테리어|Decoración
全部功能|全部功能|All actions|全メニュー|전체 메뉴|Todas las acciones
新手任务|新手任務|Tutorial|初めての方|초보 과제|Tutorial
繁殖|繁殖|Breed|繁殖|번식|Cría
捞鱼|撈魚|Net fish|魚をすくう|뜰채|Red
扩容|擴充|Expand|拡張|확장|Ampliar
鱼房|魚房|Fish room|飼育室|사육실|Sala de peces
管理|管理|Manage|管理|관리|Gestión
切换全景|切換全景|Overview|全景表示|전체 보기|Panorama
收起工具栏|收起工具列|Hide toolbar|ツールバーを隠す|도구 모음 숨기기|Ocultar barra
展开工具栏|展開工具列|Show toolbar|ツールバーを表示|도구 모음 표시|Mostrar barra
选择鱼缸|選擇魚缸|Choose a tank|水槽を選択|수조 선택|Elegir acuario
银燕神仙|銀燕神仙|Silver angelfish|シルバーエンゼル|실버 엔젤|Escalar plata
金头神仙|金頭神仙|Gold angelfish|ゴールデンエンゼル|골든 엔젤|Escalar dorado
墨燕神仙|墨燕神仙|Black angelfish|ブラックエンゼル|블랙 엔젤|Escalar negro
大理石神仙|大理石神仙|Marble angelfish|マーブルエンゼル|마블 엔젤|Escalar mármol
蓝神仙|藍神仙|Blue angelfish|ブルーエンゼル|블루 엔젤|Escalar azul
埃及神仙|埃及神仙|Altum angelfish|アルタムエンゼル|알텀 엔젤|Escalar altum
黑格尔七彩|黑格爾七彩|Heckel discus|ヘッケルディスカス|헤켈 디스커스|Disco Heckel
红松石七彩|紅松石七彩|Red turquoise|レッドターコイズ|레드 터키석|Turquesa rojo
蓝钻七彩|藍鑽七彩|Blue diamond|ブルーダイヤモンド|블루 다이아몬드|Diamante azul
鸽子红七彩|鴿子紅七彩|Pigeon blood|ピジョンブラッド|피전 블러드|Sangre de paloma
红盖七彩|紅蓋七彩|Red cover|レッドカバー|레드 커버|Disco rojo
豹点七彩|豹點七彩|Leopard discus|レオパード|레오파드 디스커스|Disco leopardo
鲫鱼|鯽魚|Goldfish|フナ|붕어|Carpín dorado
白条|白條|Sharpbelly|カワヒラ|살치|Pez de vientre afilado
帧率上限|幀率上限|Frame limit|フレーム上限|최대 FPS|Límite de FPS
垂直同步|垂直同步|VSync|垂直同期|수직 동기화|Sincronía vertical
不限|不限|Uncapped|無制限|무제한|Sin límite
装潢|裝潢|Décor|内装|인테리어|Decoración
查看游动模型|查看游動模型|Watch fish swim|泳ぐ姿を見る|헤엄치는 모습 보기|Ver al pez nadar
继续游动|繼續游動|Resume|再開|계속|Reanudar
点击鱼图欣赏游姿   ·   右键旋转   ·   新鱼需检疫 5 分钟|點擊魚圖欣賞泳姿   ·   右鍵旋轉   ·   新魚需檢疫 5 分鐘|Click a fish to preview   ·   Right-drag to rotate   ·   5 min quarantine|魚をクリックして観察   ·   右ドラッグで回転   ·   新入りは5分間検疫|물고기 클릭으로 미리 보기   ·   우클릭 드래그로 회전   ·   새 물고기는 5분간 검역|Clic para ver el pez   ·   Botón derecho para girar   ·   Cuarentena de 5 min
查看设备模型|查看設備模型|Inspect model|機器のモデルを見る|장비 모델 보기|Ver modelo
还原视角|還原視角|Reset view|視点を戻す|시점 초기화|Restablecer
点击设备图放大   ·   右键拖动旋转   ·   滚轮缩放|點擊設備圖放大   ·   右鍵拖曳旋轉   ·   滾輪縮放|Click image to inspect   ·   Right-drag to rotate   ·   Scroll to zoom|画像をクリックで拡大   ·   右ドラッグで回転   ·   ホイールでズーム|이미지 클릭으로 확대   ·   우클릭 드래그로 회전   ·   휠로 확대/축소|Clic para ampliar   ·   Arrastra con el botón derecho para girar   ·   Rueda para acercar
右键拖动旋转   ·   滚轮缩放   ·   左键平移|右鍵拖曳旋轉   ·   滾輪縮放   ·   左鍵平移|Right-drag to rotate   ·   Scroll to zoom   ·   Left-drag to pan|右ドラッグで回転   ·   ホイールでズーム   ·   左ドラッグで移動|우클릭 드래그로 회전   ·   휠로 확대/축소   ·   좌클릭 드래그로 이동|Botón derecho para girar   ·   Rueda para acercar   ·   Izquierdo para mover
选择目标鱼缸   ·   %d 尾    /    鱼缸正面实景|選擇目標魚缸   ·   %d 尾    /    魚缸正面實景|Choose a tank   ·   %d fish    /    Front view|移動先を選択   ·   %d 匹    /    水槽の正面|목적지 수조 선택   ·   %d마리    /    정면 보기|Elegir acuario   ·   %d ejemplares    /    Vista frontal
设置|設定|Settings|設定|설정|Ajustes
设置  F10|設定  F10|Settings  F10|設定  F10|설정  F10|Ajustes  F10
关闭|關閉|Close|閉じる|닫기|Cerrar
语言|語言|Language|言語|언어|Idioma
音乐|音樂|Music|音楽|음악|Música
脚步声|腳步聲|Footsteps|足音|발소리|Pasos
画质|畫質|Graphics|画質|그래픽|Gráficos
分辨率|解析度|Resolution|解像度|해상도|Resolución
流畅|流暢|Performance|軽量|성능|Rendimiento
均衡|均衡|Balanced|標準|균형|Equilibrio
精细|精細|High|高画質|높음|Alta
全屏|全螢幕|Fullscreen|全画面|전체 화면|Pantalla completa
自定义按键|自訂按鍵|Key bindings|キー設定|키 설정|Controles
下蹲|蹲下|Crouch|しゃがむ|웅크리기|Agacharse
快跑|快跑|Sprint|ダッシュ|달리기|Correr
跳跃|跳躍|Jump|ジャンプ|점프|Saltar
前进|前進|Forward|前進|앞으로|Avanzar
后退|後退|Backwards|後退|뒤로|Retroceder
左移|向左|Move left|左へ|왼쪽|Izquierda
右移|向右|Move right|右へ|오른쪽|Derecha
上浮|上浮|Ascend|浮上|상승|Subir
下潜|下潛|Dive|潜る|잠수|Bajar
请按键|請按鍵|Press a key|キーを押す|키 입력|Pulsa una tecla
保留键|保留鍵|Reserved key|使用不可|예약된 키|Tecla reservada
恢复默认按键|還原預設按鍵|Reset bindings|初期設定に戻す|기본 키 복원|Restablecer teclas
按键重复时自动互换|按鍵重複時自動互換|Assigned keys swap automatically|重複するキーは自動で入れ替わります|중복 키는 자동으로 교환됩니다|Las teclas repetidas se intercambian
按下任意按钮开始游戏|按任意鍵開始遊戲|Press any key to start|キーを押してスタート|아무 키나 눌러 시작|Pulsa una tecla para empezar
鱼缸房间|魚缸房間|Fish room|水槽の部屋|수조실|Sala
去小院|去小院|Garden|庭へ|정원|Patio
左侧玻璃推拉门或按 G|左側玻璃推拉門或按 G|Sliding doors on the left or G|左のガラス引き戸または G キー|왼쪽 유리문 또는 G 키|Puerta corredera a la izquierda o G
切换鱼缸|切換魚缸|Switch tanks|水槽を切り替える|수조 전환|Cambiar acuario
育苗室|育苗室|Nursery|育苗室|치어실|Criadero
走进育苗室|走進育苗室|Nursery|育苗室へ|치어실로|Ir al vivero
走进检疫室|走進檢疫室|Quarantine|検疫室へ|검역실로|Cuarentena
检疫室|檢疫室|Quarantine|検疫室|검역실|Cuarentena
开窗|開窗|Open|窓を開く|열기|Abrir
关窗|關窗|Close|窓を閉じる|닫기|Cerrar
回屋|回屋|Home|室内へ|집으로|Volver
走进鱼房|走進魚房|Walk in|入室|입장|Entrar
庭院鱼池|庭院魚池|Pond|庭の池|정원 연못|Estanque
管理鱼池|管理魚池|Manage pond|池の管理|연못 관리|Gestionar
回鱼缸房间|回魚缸房間|Fish room|水槽の部屋へ|수조실로|Volver a la sala
Tab 切换光标 · 按住 Alt 临时操作|Tab 切換游標 · 按住 Alt 暫時操作|Tab  Cursor    ·    Hold Alt for quick access|Tab カーソル切替  ·  Alt 長押しで一時表示|Tab 커서 전환  ·  Alt를 눌러 임시 표시|Tab  Cursor   ·   Mantén Alt para usarlo
布置|佈置|Decor|配置|배치|Decorar
全景|全景|Overview|全景|전경|Vista
环绕 / 行走|環繞 / 行走|Orbit / Walk|回転 / 歩く|회전 / 걷기|Girar / Andar
管理选中缸|管理所選缸|Manage|水槽管理|수조 관리|Gestionar
返回|返回|Back|戻る|뒤로|Volver
行走|行走|Walk|歩行|걷기|Caminar
环绕|環繞|Orbit|回転|회전|Girar
双击管理|按兩下管理|Double-click to manage|ダブルクリックで管理|더블 클릭으로 관리|Doble clic para gestionar
滚轮缩放|滾輪縮放|Wheel zoom|ホイールでズーム|휠 확대|Rueda para zoom
育苗区|育苗區|Fry|稚魚|치어|Alevines
检疫池|檢疫池|Isolation|検疫|검역|Control
仓库|倉庫|Stock|倉庫|창고|Almacén
商店|商店|Shop|店|상점|Tienda
注入清水|注入清水|Fill tank|注水|물 채우기|Llenar
换水|換水|Change water|水換え|물갈이|Cambiar agua
回主缸|回主缸|Main tank|本水槽|본 수조|Acuario
寻鱼之旅|尋魚之旅|Expedition|魚探し|탐사|Explorar
生涯邮箱|生涯信箱|Inbox|メール|우편함|Correo
♥  繁殖|♥  繁殖|♥ Breed|♥ 繁殖|♥ 번식|♥ Criar
更新公告|更新公告|News|お知らせ|새 소식|Noticias
家族血统|家族血統|Lineage|血統|혈통|Linajes
定向选育|定向選育|Selection|選別|선별|Selección
进入房间|進入房間|Enter room|部屋に入る|방에 들어가기|Entrar
回到鱼缸|回到魚缸|Return|水槽へ|돌아가기|Volver
常规商店|一般商店|Fish|生体|물고기|Peces
每日商店|每日商店|Daily|日替り|오늘|Diario
我的仓库|我的倉庫|Stock|倉庫|창고|Almacén
设备|設備|Gear|機器|장비|Equipo
窗景|窗景|Views|景色|풍경|Vistas
鱼食|魚食|Food|餌|먹이|Comida
繁殖设备|繁殖設備|Breeding|繁殖用品|번식 장비|Cría
家具|傢俱|Furniture|家具|가구|Muebles
野采装备室|野採裝備室|Field equipment|採集装備|탐사 장비|Equipamiento
鱼房全景|魚房全景|All tanks|全水槽|전체 수조|Vista general
检疫区扩容|擴充檢疫區|Expand racks|検疫棚の増設|검역실 확장|Ampliar
设备管理|設備管理|Equipment|機器の管理|장비 관리|Equipamiento
隐藏|隱藏|Hide|隠す|숨기기|Ocultar
显示|顯示|Show|表示|표시|Mostrar
拆卸|拆卸|Remove|外す|해제|Quitar
安装|安裝|Install|設置|설치|Instalar
已安装|已安裝|Installed|設置済み|설치됨|Instalado
已收纳|已收納|In storage|保管中|보관 중|Guardado
一键隐藏设备|隱藏全部設備|Hide all equipment|すべて隠す|모두 숨기기|Ocultar todo
恢复单件显示设置|還原個別顯示設定|Restore visibility|表示設定に戻す|표시 설정 복원|Restaurar visibilidad
光照计划|照明排程|Light schedule|照明スケジュール|조명 일정|Horario de luz
开灯时间|開燈時間|Lights on|点灯|켜는 시간|Encendido
关灯时间|關燈時間|Lights off|消灯|끄는 시간|Apagado
色温|色溫|Color temperature|色温度|색온도|Temperatura de color
亮度|亮度|Brightness|明るさ|밝기|Brillo
开启定时|開啟定時|Enable timer|タイマー入|타이머 켜기|Activar temporizador
关闭定时|關閉定時|Disable timer|タイマー切|타이머 끄기|Desactivar temporizador
标准水草灯|標準水草燈|Plant light|水草ライト|수초 조명|Luz para plantas
晨昏定时灯|晨昏定時燈|Day timer light|タイマーライト|타이머 조명|Luz con temporizador
全光谱调光灯|全光譜調光燈|Full spectrum light|調光フルスペクトル|풀 스펙트럼|Espectro completo
挂壁过滤|外掛過濾|Hang-on filter|外掛けフィルター|걸이식 여과기|Filtro de mochila
静音外置桶|靜音圓桶|Quiet canister|静音外部フィルター|저소음 외부 여과기|Filtro externo
大流量底滤|大流量底濾|High-flow sump|大流量サンプ|대용량 섬프|Filtro de sumidero
切换型号|切換型號|Switch model|機種変更|모델 변경|Cambiar modelo
已启用|使用中|Active|使用中|사용 중|Activo
温控与灯光|溫控與燈光|Climate & lights|温度・照明|온도와 조명|Clima y luces
用电账单|電費帳單|Power|電力|전력|Energía
庭院漫步|庭院漫步|Walk|散歩|산책|Pasear
庭院|庭院|Garden|庭園|정원|Jardín
天台花园|屋頂花園|Rooftop|屋上庭園|옥상 정원|Azotea
海景小院|海景小院|Sea terrace|海辺の庭|바다 정원|Terraza
林中小院|林中小院|Woodland|森の庭|숲 정원|Bosque
跟随一条鱼|跟隨一條魚|Follow a fish|魚を追う|물고기 따라가기|Seguir un pez
方向键或 WASD 移动  ·  按住右键环顾  ·  全景回到池边|方向鍵或 WASD 移動  ·  按住右鍵環顧  ·  全景回到池邊|Arrows or movement keys to walk   ·   Hold right mouse to look   ·   Overview for pond|矢印キーで移動  ·  右ドラッグで見回す  ·  全景で池へ|방향키로 이동  ·  우클릭 드래그로 둘러보기  ·  전경으로 연못 보기|Flechas para caminar   ·   Arrastra con el botón derecho para mirar   ·   Vista para ver el estanque
金币|金幣|Coins|コイン|코인|Monedas
金币 %d    主缸 %d/%d    检疫 %d/%d|金幣 %d    主缸 %d/%d    檢疫 %d/%d|%d coins   Tank %d/%d   QT %d/%d|%d 枚    本水槽 %d/%d    検疫 %d/%d|%d 코인   수조 %d/%d   검역 %d/%d|%d monedas  Acuario %d/%d  Aisl. %d/%d
金币不足|金幣不足|Not enough coins|コイン不足|코인이 부족합니다|Faltan monedas
购买   %d 金币|購買   %d 金幣|Buy   %d coins|購入   %d 枚|구매   %d 코인|Comprar   %d monedas
购买 %d 金币|購買 %d 金幣|Buy %d|購入 %d 枚|구매 %d|Comprar %d
小型|小型|Small|小型|소형|Pequeño
中型|中型|Medium|中型|중형|Mediano
大型|大型|Large|大型|대형|Grande
检疫|檢疫|Quarantine|検疫|검역|Cuarentena
当前缸架|目前缸架|Rack|水槽棚|현재 선반|Estante
换组|換組|Next|次へ|다음|Otra
体长|體長|Length|体長|몸길이|Talla
空位|空位|Free|空き|빈칸|Libre
检疫完成|檢疫完成|Ready to move|検疫完了|검역 완료|Listo
移入主缸|移入主缸|To tank|本水槽へ|수조로|Al acuario
请先给主缸注水|請先為主缸注水|Fill the tank first|先に注水してください|먼저 물을 채우세요|Llena el acuario
亚甲基蓝|亞甲藍|Methylene blue|メチレンブルー|메틸렌 블루|Azul de metileno
滴入亚甲基蓝|滴入亞甲藍|Add blue|薬液を入れる|약품 투여|Añadir azul
加速中|加速中|Boost|加速中|가속 중|Activo
缺少合适尺寸的空缸，请到检疫区扩容|沒有合適尺寸的空缸，請擴充檢疫區|No suitable tank. Expand quarantine.|適した空き水槽がありません。検疫棚を増設してください。|맞는 수조가 없습니다. 검역실을 확장하세요.|No hay tanque adecuado. Amplía la cuarentena.
仅隐藏外观 · 设备继续运转|僅隱藏外觀 · 設備繼續運轉|Hidden gear keeps working|非表示中も稼働します|숨겨도 장비는 작동합니다|El equipo oculto sigue activo
挂壁循环过滤器|外掛循環過濾器|Hang-on filter|外掛けフィルター|걸이식 여과기|Filtro de mochila
恒温加热棒|恆溫加熱棒|Heater|ヒーター|히터|Calentador
水草灯|水草燈|Plant light|水草ライト|수초 조명|Luz para plantas
电子温度计|電子溫度計|Thermometer|温度計|온도계|Termómetro
水质监测|水質監測|Water monitor|水質計|수질 측정|Monitor de agua
水质检测仪|水質檢測儀|Water monitor|水質計|수질 측정기|Monitor de agua
CO₂ 监测|CO₂ 監測|CO₂ monitor|CO₂ 測定器|CO₂ 측정기|Monitor de CO₂
CO₂ 供气|CO₂ 供氣|CO₂ supply|CO₂ 添加|CO₂ 공급|Inyector de CO₂
夹式降温风扇|夾式降溫風扇|Cooling fan|冷却ファン|냉각 팬|Ventilador
挂壁冷水机|外掛冷水機|Chiller|クーラー|냉각기|Enfriador
磁吸防跳网|磁吸防跳網|Magnetic lid|飛び出し防止ネット|자석 덮개|Tapa magnética
自动补水器|自動補水器|Auto top-off|自動給水器|자동 급수기|Relleno automático
背景板|背景板|Backdrop|背景板|배경판|Fondo
常规照明|一般照明|Standard lighting|通常照明|기본 조명|Luz estándar
每日定时 · 功率 +12%|每日定時 · 功率 +12%|Daily timer · +12% power|毎日タイマー · 電力 +12%|매일 예약 · 전력 +12%|Temporizador · +12% potencia
定时 / 亮度 / 色温 · 功率 +40%|定時 / 亮度 / 色溫 · 功率 +40%|Timer · dimmer · tint · +40%|タイマー・調光・調色 +40%|예약 · 밝기 · 색온도 +40%|Hora · brillo · tono +40%
游戏时间 · 支持跨午夜|遊戲時間 · 支援跨午夜|Game time · overnight OK|ゲーム内時刻・日またぎ可|게임 시간 · 자정 경과 가능|Hora del juego · admite noche
水草造景|水草造景|Aquascape|水景作り|수조 꾸미기|Paisaje
打理水草|打理水草|Plant care|水草の手入れ|수초 관리|Plantas
底砂 ▾|底砂 ▾|Sand ▾|砂 ▾|모래 ▾|Arena ▾
石景 ▾|石景 ▾|Stone ▾|石 ▾|돌 ▾|Roca ▾
沉木 ▾|沉木 ▾|Wood ▾|流木 ▾|유목 ▾|Tronco ▾
水草 ▾|水草 ▾|Plants ▾|水草 ▾|수초 ▾|Plantas ▾
移动|移動|Move|移動|이동|Mover
移除|移除|Remove|除去|제거|Quitar
完成|完成|Done|完了|완료|Listo
野采篮|野採籃|Basket|かご|채집통|Cesta
喂食|餵食|Feed|餌やり|먹이 주기|Alimentar
投喂|餵食|Feed|餌やり|먹이|Dar
续喂|繼續餵食|Resume|続ける|계속|Seguir
结束投喂|結束餵食|Stop feeding|終了|먹이 중지|Terminar
批量管理|批次管理|Manage|一括管理|일괄 관리|Gestionar
当前主缸|目前主缸|Tank|本水槽|본 수조|Acuario
仓库鱼池|倉庫魚池|Storage|倉庫池|보관 연못|Reserva
室外鱼池|室外魚池|Pond|庭の池|연못|Estanque
全选可用|全選可用|Select all|全選択|모두 선택|Todos
取消勾选|取消勾選|Clear|解除|해제|Ninguno
锁定所选|鎖定所選|Lock|ロック|잠금|Bloquear
解锁所选|解鎖所選|Unlock|解除|해제|Liberar
送入仓库|送入倉庫|Store|倉庫に送る|보관하기|Guardar
高清赏鱼|高畫質賞魚|View fish|魚を見る|물고기 보기|Ver pez
重置视角|重設視角|Reset view|視点リセット|시점 초기화|Centrar
返回鱼只详情|返回魚隻詳情|Fish details|詳細へ|상세 정보|Detalles
取消|取消|Cancel|取消|취소|Cancelar
使用|使用|Use|使う|사용|Usar
暂停|暫停|Pause|停止|중지|Pausar
开启|開啟|On|入|켜기|Activar
切换窗景|切換窗景|Change view|景色を変更|전망 변경|Cambiar vista
跳过换水动画|略過換水動畫|Skip|スキップ|건너뛰기|Omitir
一键领取补给|領取全部補給|Collect all|一括受取|모두 받기|Recoger todo
向下滚动查看往期更新   ·   可直接选择定向选育|往下捲動查看歷史更新   ·   可直接選擇定向選育|Scroll for earlier updates   ·   Select breeding above|スクロールで過去の更新を表示|아래로 내려 지난 업데이트 보기|Desplázate para ver las novedades anteriores
喂食 %d 次   ·   负担 %d%%|餵食 %d 次   ·   負擔 %d%%|Fed %d   ·   Load %d%%|給餌 %d 回   ·   負荷 %d%%|먹이 %d회   ·   부하 %d%%|Comidas %d · Carga %d%%
水族日记|水族日誌|Journal|飼育日誌|사육 일지|Diario
水下相机|水下相機|Camera|水中カメラ|수중 카메라|Cámara
沉浸观察|沉浸觀察|Observe|観察|관찰|Observar
拍摄|拍攝|Capture|撮影|촬영|Foto
自由观察|自由觀察|Free view|自由観察|자유 시점|Vista libre
未解锁|未解鎖|Locked|未解放|잠김|Bloqueado
精英|菁英|Elite|上級|특별|Élite
Lv. %d 解锁|Lv. %d 解鎖|Unlock at Lv. %d|Lv. %d で解放|Lv. %d 해제|Nivel %d
公鱼  %d 金币|公魚  %d 金幣|♂  %d|オス  %d|수컷  %d|Macho %d
母鱼  %d 金币|母魚  %d 金幣|♀  %d|メス  %d|암컷  %d|Hembra %d
公鱼|公魚|♂|オス|수컷|♂
母鱼|母魚|♀|メス|암컷|♀
已开启   ·   点此关闭|已開啟   ·   點此關閉|On · Switch off|オン · 消す|켜짐 · 끄기|Encendido · Apagar
已关闭   ·   点此开启|已關閉   ·   點此開啟|Off · Switch on|オフ · 点ける|꺼짐 · 켜기|Apagado · Encender
免费补水|免費補水|Refill|給水|보충|Rellenar
适温明细|適溫明細|Limits|適温|적정 수온|Rangos
主缸设备|主缸設備|Equipment|水槽機器|수조 장비|Equipamiento
新鱼检疫 5 分钟，不占主缸位置。期满可继续暂养，有空位时手动移入主缸。|新魚檢疫 5 分鐘，期滿後可手動移入主缸。|Quarantine lasts 5 minutes. Move fish into your tank when ready.|検疫は5分間です。終了後、手動で水槽へ移せます。|검역은 5분입니다. 완료 후 직접 수조로 옮기세요.|La cuarentena dura 5 minutos. Después podrás trasladar los peces.
补水只补蒸发量，不替代换水。水位最低 90%，偏离适温不会导致死亡。|補水僅補充蒸發量，仍需換水。水位最低 90%。|Top up evaporation and change the water separately. Minimum level 90%.|足し水と水換えは別です。最低水位は90%です。|증발한 물 보충과 물갈이는 별개입니다. 최저 수위 90%.|El relleno solo compensa la evaporación. Nivel mínimo del 90 %.
橙斑孔雀鱼|橙斑孔雀魚|Orange Spot guppy|オレンジスポットグッピー|오렌지 스팟 구피|Mancha naranja
礼服孔雀鱼|禮服孔雀魚|Tuxedo guppy|タキシードグッピー|턱시도 구피|Esmoquin
草尾孔雀鱼|草尾孔雀魚|Grass Tail guppy|グラスグッピー|그라스 구피|Cola de hierba
紫蓝孔雀鱼|紫藍孔雀魚|Blue Violet guppy|ブルーバイオレットグッピー|블루 바이올렛 구피|Violeta
玫瑰孔雀鱼|玫瑰孔雀魚|Rose guppy|ローズグッピー|로즈 구피|Rosa
金属蓝孔雀鱼|金屬藍孔雀魚|Metal Blue guppy|メタルブルーグッピー|메탈 블루 구피|Azul metálico
白金孔雀鱼|白金孔雀魚|Platinum guppy|プラチナグッピー|플래티넘 구피|Platino
蛇纹孔雀鱼|蛇紋孔雀魚|Snakeskin guppy|スネークスキングッピー|스네이크스킨 구피|Piel de serpiente
马赛克孔雀鱼|馬賽克孔雀魚|Mosaic guppy|モザイクグッピー|모자이크 구피|Mosaico
玻璃种孔雀鱼|玻璃種孔雀魚|Glass guppy|グラスボディグッピー|글라스 구피|Cristal
全红孔雀鱼|全紅孔雀魚|Full Red guppy|フルレッドグッピー|풀 레드 구피|Rojo intenso
蓝草尾孔雀鱼|藍草尾孔雀魚|Blue Grass guppy|ブルーグラスグッピー|블루 그라스 구피|Hierba azul
黄虎纹孔雀鱼|黃虎紋孔雀魚|Yellow Tiger guppy|イエロータイガーグッピー|옐로 타이거 구피|Tigre amarillo
樱花粉孔雀鱼|櫻花粉孔雀魚|Cherry Blossom guppy|桜色グッピー|벚꽃 구피|Flor de cerezo
黑礼服孔雀鱼|黑禮服孔雀魚|Black Tuxedo guppy|ブラックタキシードグッピー|블랙 턱시도 구피|Esmoquin negro
银河孔雀鱼|銀河孔雀魚|Galaxy guppy|ギャラクシーグッピー|갤럭시 구피|Galaxia
红绿灯|紅綠燈|Neon tetra|ネオンテトラ|네온테트라|Tetra neón
宝莲灯|寶蓮燈|Cardinal tetra|カージナルテトラ|카디널테트라|Tetra cardenal
绿莲灯|綠蓮燈|Green neon|グリーンネオン|그린 네온|Neón verde
红鼻剪刀|紅鼻剪刀|Rummy-nose|ラミーノーズ|러미노즈|Borracho
黑莲灯|黑蓮燈|Black neon|ブラックネオン|블랙 네온|Neón negro
火焰灯|火焰燈|Flame tetra|フレームテトラ|플레임 테트라|Tetra llama
黑裙鱼|黑裙魚|Black skirt|ブラックテトラ|블랙 테트라|Monjita
柠檬灯|檸檬燈|Lemon tetra|レモンテトラ|레몬 테트라|Tetra limón
红眼灯|紅眼燈|Red-eye tetra|レッドアイテトラ|레드아이|Tetra de ojos rojos
刚果灯|剛果燈|Congo tetra|コンゴテトラ|콩고 테트라|Tetra del Congo
钻石灯|鑽石燈|Diamond tetra|ダイヤモンドテトラ|다이아몬드 테트라|Tetra diamante
玻璃血鳍|玻璃血鰭|Glass bloodfin|グラスブラッドフィン|글라스 블러드핀|Aleta roja de cristal
洛雷托灯（红尾金线灯）|洛雷托燈|Loreto tetra|ロレトテトラ|로레토 테트라|Tetra loreto
红扯旗|紅扯旗|Serpae tetra|レッドテトラ|세르파에|Tetra serpa
宽鳍鱲|寬鰭鱲|Pale chub|オイカワ|피라미|Zacco platypus
子陵吻虾虎鱼|子陵吻鰕虎魚|R. giurinus|ゴクラクハゼ|갈문망둑|R. giurinus
双斑吻虾虎鱼|雙斑吻鰕虎魚|Rhinogobius duospilus|Rhinogobius duospilus|Rhinogobius duospilus|Rhinogobius duospilus
周氏吻虾虎鱼|周氏吻鰕虎魚|Rhinogobius zhoui|Rhinogobius zhoui|Rhinogobius zhoui|Rhinogobius zhoui
紫身枝牙虾虎鱼|紫身枝牙鰕虎魚|Stiphodon atropurpureus|Stiphodon atropurpureus|Stiphodon atropurpureus|Stiphodon atropurpureus
西蒙氏枝牙虾虎鱼|西蒙氏枝牙鰕虎魚|Stiphodon semoni|Stiphodon semoni|Stiphodon semoni|Stiphodon semoni
线纹平鳍鳅|線紋平鳍鰍|Sewellia lineolata|Sewellia lineolata|Sewellia lineolata|Sewellia lineolata
星点腹吸鳅|星點腹吸鰍|Gastromyzon scitulus|Gastromyzon scitulus|Gastromyzon scitulus|Gastromyzon scitulus
大斑小精灵|大斑小精靈|Otocinclus macrospilus|Otocinclus macrospilus|Otocinclus macrospilus|Otocinclus macrospilus
戴氏吻虾虎鱼|戴氏吻鰕虎魚|R. davidi|R. davidi|R. davidi|R. davidi
黄河鲤|黃河鯉|Yellow River carp|黄河コイ|황허 잉어|Carpa del río Amarillo
翘嘴鲌|翹嘴鮊|Topmouth culter|カワヒラ|강준치|Culter alburnus
七彩雷龙|七彩雷龍|Rainbow snakehead|レインボースネークヘッド|레인보우 스네이크헤드|Channa bleheri
月鳢|月鱧|Chinese snakehead|コウタイ|칠성가물치|Channa asiatica
黄金眼镜蛇雷龙|黃金眼鏡蛇雷龍|Golden cobra|ゴールデンコブラ|골든 코브라|Cobra dorada
乌鳢|烏鱧|Northern snakehead|カムルチー|가물치|Channa argus
冰火雷龙|冰火雷龍|Fire & Ice|ファイヤー＆アイス|파이어 앤 아이스|Fuego y hielo
蓝月光雷龙|藍月光雷龍|Blue Moon|ブルームーン|블루 문|Luna azul
巴卡雷龙|巴卡雷龍|Barca snakehead|バルカ|바르카|Channa barca
七彩海象雷龙|七彩海象雷龍|Ocellated snakehead|プレウロフタルマ|오셀레이트|Channa pleurophthalma
鬼王雷龙|鬼王雷龍|Stewart’s snakehead|スチュワート|스튜어트|Channa stewartii
当前主缸 %d cm   ·   向下滚动查看探测设备与新缸规格|主缸 %d cm   ·   向下捲動查看其他設備|Tank %d cm · Scroll for sensors and tanks|水槽 %d cm · 下にスクロールで他の機器|수조 %d cm · 아래로 내려 장비 보기|Acuario %d cm · Desplázate para ver más
成长与繁育|成長與繁育|Growth & breeding|成長と繁殖|성장과 번식|Crecimiento y cría
功率|功率|Power|電力|전력|Potencia
缸顶照明|缸頂照明|Tank light|水槽照明|수조 조명|Luz del acuario
风速|風速|Speed|風速|풍속|Velocidad
目标温度|目標溫度|Setpoint|設定温度|목표 수온|Temperatura
时|時| h|時|시| h
春|春|Spring|春|봄|Prim.
夏|夏|Summer|夏|여름|Ver.
秋|秋|Fall|秋|가을|Oto.
冬|冬|Winter|冬|겨울|Inv.
晴|晴|Sun|晴れ|맑음|Sol
多云|多雲|Cloudy|曇り|흐림|Nubes
雨|雨|Rain|雨|비|Lluvia
普通|普通|Common|通常|일반|Común
少见|少見|Unusual|希少|고급|Inusual
稀有|稀有|Rare|レア|희귀|Raro
珍稀|珍稀|Epic|極稀|특급|Épico
小C|小C|Small C|小C|스몰 C|C corta
大C|大C|Large C|大C|라지 C|C grande
粗C|粗C|Wide C|太C|와이드 C|C ancha
缎带|緞帶|Ribbon|リボン|리본|Cinta
长鳍|長鰭|Longfin|ロングフィン|롱핀|Aleta larga
"""
