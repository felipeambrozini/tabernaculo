<script lang="ts">
	// Font Awesome, os mesmos ícones do Flutter (font_awesome_flutter):
	// nome igual ao FontAwesomeIcons, solidX é a versão cheia.
	import { faAngleRight as faAngleRight, faArrowDown as faArrowDown, faArrowLeft as faArrowLeft, faArrowRight as faArrowRight, faArrowRotateLeft as faArrowRotateLeft, faArrowUp as faArrowUp, faArrowUpFromBracket as faArrowUpFromBracket, faArrowsRotate as faArrowsRotate, faBellSlash as faBellSlash, faBook as faBook, faBookBible as faBookBible, faBookBookmark as faBookBookmark, faBookOpen as faBookOpen, faBookOpenReader as faBookOpenReader, faBroom as faBroom, faCalendarPlus as faCalendarPlus, faCheck as faCheck, faChevronDown as faChevronDown, faChevronLeft as faChevronLeft, faChevronRight as faChevronRight, faCircleInfo as faCircleInfo, faClockRotateLeft as faClockRotateLeft, faDove as faDove, faDownload as faDownload, faEllipsisVertical as faEllipsisVertical, faFeatherPointed as faFeatherPointed, faFilter as faFilter, faFlagCheckered as faFlagCheckered, faGlobe as faGlobe, faGripLines as faGripLines, faGripVertical as faGripVertical, faHeadphones as faHeadphones, faHourglassEnd as faHourglassEnd, faHourglassHalf as faHourglassHalf, faHourglassStart as faHourglassStart, faLink as faLink, faListOl as faListOl, faListUl as faListUl, faLock as faLock, faMagnifyingGlass as faMagnifyingGlass, faMagnifyingGlassMinus as faMagnifyingGlassMinus, faMobileScreen as faMobileScreen, faPaperPlane as faPaperPlane, faPause as faPause, faPenToSquare as faPenToSquare, faPhone as faPhone, faPlay as faPlay, faPlugCircleXmark as faPlugCircleXmark, faPlus as faPlus, faRightFromBracket as faRightFromBracket, faRightToBracket as faRightToBracket, faScaleBalanced as faScaleBalanced, faScrewdriverWrench as faScrewdriverWrench, faShareNodes as faShareNodes, faShieldHalved as faShieldHalved, faSliders as faSliders, faTableCellsLarge as faTableCellsLarge, faBookmark as faBookmark, faCalendarDays as faCalendarDays, faCircle as faCircle, faComments as faComments, faMoon as faMoon, faSun as faSun, faStop as faStop, faTimeline as faTimeline, faTrash as faTrash, faTriangleExclamation as faTriangleExclamation, faUpload as faUpload, faUserGroup as faUserGroup, faVolumeHigh as faVolumeHigh, faXmark as faXmark, faHeart as faHeart, faHouse as faHouse, faStar as faStar, faGear as faGear, faRotateLeft as faRotateLeft, faRotateRight as faRotateRight, faForward as faForward, faBackward as faBackward, faEllipsis as faEllipsis } from '@fortawesome/free-solid-svg-icons';
	import { faBell as faBellRegular, faUser as faUserRegular, faCopy as faCopyRegular, faFlag as faFlagRegular, faBookmark as faBookmarkRegular, faCalendarCheck as faCalendarCheckRegular, faCalendarDays as faCalendarDaysRegular, faCircle as faCircleRegular, faCircleCheck as faCircleCheckRegular, faCirclePause as faCirclePauseRegular, faCirclePlay as faCirclePlayRegular, faCircleQuestion as faCircleQuestionRegular, faCircleUser as faCircleUserRegular, faCommentDots as faCommentDotsRegular, faComments as faCommentsRegular, faFileLines as faFileLinesRegular, faMoon as faMoonRegular, faSun as faSunRegular, faHeart as faHeartRegular, faStar as faStarRegular } from '@fortawesome/free-regular-svg-icons';
	import { faApple as faAppleBrand, faGoogle as faGoogleBrand, faWhatsapp as faWhatsappBrand } from '@fortawesome/free-brands-svg-icons';

	const icones = {
	angleRight: faAngleRight,
	apple: faAppleBrand,
	arrowDown: faArrowDown,
	arrowLeft: faArrowLeft,
	arrowRight: faArrowRight,
	arrowRotateLeft: faArrowRotateLeft,
	arrowUp: faArrowUp,
	arrowUpFromBracket: faArrowUpFromBracket,
	arrowsRotate: faArrowsRotate,
	bell: faBellRegular,
	bellSlash: faBellSlash,
	book: faBook,
	bookBible: faBookBible,
	bookBookmark: faBookBookmark,
	bookOpen: faBookOpen,
	bookOpenReader: faBookOpenReader,
	bookmark: faBookmarkRegular,
	broom: faBroom,
	calendarCheck: faCalendarCheckRegular,
	calendarDays: faCalendarDaysRegular,
	calendarPlus: faCalendarPlus,
	check: faCheck,
	chevronDown: faChevronDown,
	chevronLeft: faChevronLeft,
	chevronRight: faChevronRight,
	circle: faCircleRegular,
	circleCheck: faCircleCheckRegular,
	circleInfo: faCircleInfo,
	circlePause: faCirclePauseRegular,
	circlePlay: faCirclePlayRegular,
	circleQuestion: faCircleQuestionRegular,
	circleUser: faCircleUserRegular,
	clockRotateLeft: faClockRotateLeft,
	commentDots: faCommentDotsRegular,
	comments: faCommentsRegular,
	copy: faCopyRegular,
	dove: faDove,
	download: faDownload,
	ellipsisVertical: faEllipsisVertical,
	featherPointed: faFeatherPointed,
	fileLines: faFileLinesRegular,
	filter: faFilter,
	flag: faFlagRegular,
	flagCheckered: faFlagCheckered,
	globe: faGlobe,
	google: faGoogleBrand,
	gripLines: faGripLines,
	gripVertical: faGripVertical,
	headphones: faHeadphones,
	hourglassEnd: faHourglassEnd,
	hourglassHalf: faHourglassHalf,
	hourglassStart: faHourglassStart,
	link: faLink,
	listOl: faListOl,
	listUl: faListUl,
	lock: faLock,
	magnifyingGlass: faMagnifyingGlass,
	magnifyingGlassMinus: faMagnifyingGlassMinus,
	mobileScreen: faMobileScreen,
	moon: faMoonRegular,
	paperPlane: faPaperPlane,
	pause: faPause,
	penToSquare: faPenToSquare,
	phone: faPhone,
	play: faPlay,
	plugCircleXmark: faPlugCircleXmark,
	plus: faPlus,
	rightFromBracket: faRightFromBracket,
	rightToBracket: faRightToBracket,
	scaleBalanced: faScaleBalanced,
	screwdriverWrench: faScrewdriverWrench,
	shareNodes: faShareNodes,
	shieldHalved: faShieldHalved,
	sliders: faSliders,
	tableCellsLarge: faTableCellsLarge,
	solidBookmark: faBookmark,
	solidCalendarDays: faCalendarDays,
	solidCircle: faCircle,
	solidComments: faComments,
	solidMoon: faMoon,
	solidSun: faSun,
	stop: faStop,
	sun: faSunRegular,
	timeline: faTimeline,
	trash: faTrash,
	triangleExclamation: faTriangleExclamation,
	upload: faUpload,
	user: faUserRegular,
	userGroup: faUserGroup,
	volumeHigh: faVolumeHigh,
	whatsapp: faWhatsappBrand,
	xmark: faXmark,
	heart: faHeartRegular,
	solidHeart: faHeart,
	star: faStarRegular,
	solidStar: faStar,
	gear: faGear,
	house: faHouse,
	solidHouse: faHouse,
	rotateLeft: faRotateLeft,
	rotateRight: faRotateRight,
	forward: faForward,
	backward: faBackward,
	ellipsis: faEllipsis,
	} as const;


	let { nome, tamanho = 20 }: { nome: keyof typeof icones; tamanho?: number } = $props();
	const icone = $derived(icones[nome]);
</script>

<svg
	width={tamanho}
	height={tamanho}
	viewBox="0 0 {icone.icon[0]} {icone.icon[1]}"
	fill="currentColor"
	aria-hidden="true"
	focusable="false"
>
	<path d={icone.icon[4] as string} />
</svg>

<style>
	svg {
		flex: none;
		display: block;
	}
</style>
