// Weather Tracker App
// API Configuration - You'll need to get your own API key from OpenWeatherMap
const API_KEY = 'YOUR_API_KEY_HERE'; // Replace with your OpenWeatherMap API key
const API_BASE_URL = 'https://api.openweathermap.org/data/2.5';

// DOM Elements
const cityInput = document.getElementById('cityInput');
const searchBtn = document.getElementById('searchBtn');
const currentLocationBtn = document.getElementById('currentLocationBtn');
const loading = document.getElementById('loading');
const errorDiv = document.getElementById('error');
const errorText = document.getElementById('errorText');
const weatherDisplay = document.getElementById('weatherDisplay');

// Weather Icon Mapping
const weatherIcons = {
    '01d': 'wi-day-sunny',
    '01n': 'wi-night-clear',
    '02d': 'wi-day-cloudy',
    '02n': 'wi-night-alt-cloudy',
    '03d': 'wi-cloud',
    '03n': 'wi-cloud',
    '04d': 'wi-cloudy',
    '04n': 'wi-cloudy',
    '09d': 'wi-showers',
    '09n': 'wi-showers',
    '10d': 'wi-day-rain',
    '10n': 'wi-night-alt-rain',
    '11d': 'wi-thunderstorm',
    '11n': 'wi-thunderstorm',
    '13d': 'wi-snow',
    '13n': 'wi-snow',
    '50d': 'wi-fog',
    '50n': 'wi-fog'
};

// Event Listeners
searchBtn.addEventListener('click', handleSearch);
cityInput.addEventListener('keypress', (e) => {
    if (e.key === 'Enter') handleSearch();
});
currentLocationBtn.addEventListener('click', getCurrentLocationWeather);

// Initialize app with a default city
window.addEventListener('load', () => {
    fetchWeather('London');
});

// Handle search
function handleSearch() {
    const city = cityInput.value.trim();
    if (city) {
        fetchWeather(city);
    } else {
        showError('Please enter a city name');
    }
}

// Get current location weather
function getCurrentLocationWeather() {
    if (navigator.geolocation) {
        showLoading();
        navigator.geolocation.getCurrentPosition(
            (position) => {
                const { latitude, longitude } = position.coords;
                fetchWeatherByCoords(latitude, longitude);
            },
            (error) => {
                hideLoading();
                showError('Unable to retrieve your location. Please enable location services.');
            }
        );
    } else {
        showError('Geolocation is not supported by your browser');
    }
}

// Fetch weather by city name
async function fetchWeather(city) {
    showLoading();
    hideError();

    try {
        // Current weather
        const currentWeatherUrl = `${API_BASE_URL}/weather?q=${encodeURIComponent(city)}&units=metric&appid=${API_KEY}`;
        const currentResponse = await fetch(currentWeatherUrl);
        
        if (!currentResponse.ok) {
            throw new Error(currentResponse.status === 404 ? 'City not found' : 'Failed to fetch weather data');
        }
        
        const currentData = await currentResponse.json();

        // 5-day forecast
        const forecastUrl = `${API_BASE_URL}/forecast?q=${encodeURIComponent(city)}&units=metric&appid=${API_KEY}`;
        const forecastResponse = await fetch(forecastUrl);
        const forecastData = await forecastResponse.json();

        hideLoading();
        displayWeather(currentData, forecastData);
    } catch (error) {
        hideLoading();
        showError(error.message || 'An error occurred while fetching weather data');
    }
}

// Fetch weather by coordinates
async function fetchWeatherByCoords(lat, lon) {
    showLoading();
    hideError();

    try {
        // Current weather
        const currentWeatherUrl = `${API_BASE_URL}/weather?lat=${lat}&lon=${lon}&units=metric&appid=${API_KEY}`;
        const currentResponse = await fetch(currentWeatherUrl);
        
        if (!currentResponse.ok) {
            throw new Error('Failed to fetch weather data');
        }
        
        const currentData = await currentResponse.json();

        // 5-day forecast
        const forecastUrl = `${API_BASE_URL}/forecast?lat=${lat}&lon=${lon}&units=metric&appid=${API_KEY}`;
        const forecastResponse = await fetch(forecastUrl);
        const forecastData = await forecastResponse.json();

        hideLoading();
        displayWeather(currentData, forecastData);
    } catch (error) {
        hideLoading();
        showError(error.message || 'An error occurred while fetching weather data');
    }
}

// Display weather data
function displayWeather(current, forecast) {
    // Location and date
    document.getElementById('locationName').textContent = `${current.name}, ${current.sys.country}`;
    document.getElementById('currentDate').textContent = formatDate(new Date());

    // Weather icon
    const iconCode = current.weather[0].icon;
    const weatherIcon = document.getElementById('weatherIcon');
    weatherIcon.className = `wi ${weatherIcons[iconCode] || 'wi-day-sunny'}`;

    // Temperature and description
    document.getElementById('temperature').textContent = Math.round(current.main.temp);
    document.getElementById('weatherDescription').textContent = current.weather[0].description;

    // Weather details
    document.getElementById('feelsLike').textContent = `${Math.round(current.main.feels_like)}°C`;
    document.getElementById('humidity').textContent = `${current.main.humidity}%`;
    document.getElementById('windSpeed').textContent = `${current.wind.speed} m/s`;
    document.getElementById('pressure').textContent = `${current.main.pressure} hPa`;
    document.getElementById('sunrise').textContent = formatTime(current.sys.sunrise);
    document.getElementById('sunset').textContent = formatTime(current.sys.sunset);

    // Cloud provider badge (simulated - alternates between AWS and Azure)
    const providers = ['AWS', 'Azure'];
    const randomProvider = providers[Math.floor(Math.random() * providers.length)];
    document.getElementById('cloudProvider').textContent = `Served from ${randomProvider}`;

    // Display forecast
    displayForecast(forecast);

    // Show weather display
    weatherDisplay.classList.remove('hidden');
}

// Display 5-day forecast
function displayForecast(forecast) {
    const forecastContainer = document.getElementById('forecastCards');
    forecastContainer.innerHTML = '';

    // Get one forecast per day (at 12:00)
    const dailyForecasts = forecast.list.filter(item => 
        item.dt_txt.includes('12:00:00')
    ).slice(0, 5);

    dailyForecasts.forEach(day => {
        const card = document.createElement('div');
        card.className = 'forecast-card';

        const date = new Date(day.dt * 1000);
        const iconCode = day.weather[0].icon;
        const temp = Math.round(day.main.temp);
        const description = day.weather[0].description;

        card.innerHTML = `
            <div class="forecast-date">${formatForecastDate(date)}</div>
            <i class="wi ${weatherIcons[iconCode] || 'wi-day-sunny'} forecast-icon"></i>
            <div class="forecast-temp">${temp}°C</div>
            <div class="forecast-desc">${description}</div>
        `;

        forecastContainer.appendChild(card);
    });
}

// Utility Functions
function showLoading() {
    loading.classList.remove('hidden');
    weatherDisplay.classList.add('hidden');
}

function hideLoading() {
    loading.classList.add('hidden');
}

function showError(message) {
    errorText.textContent = message;
    errorDiv.classList.remove('hidden');
    weatherDisplay.classList.add('hidden');
}

function hideError() {
    errorDiv.classList.add('hidden');
}

function formatDate(date) {
    const options = { 
        weekday: 'long', 
        year: 'numeric', 
        month: 'long', 
        day: 'numeric' 
    };
    return date.toLocaleDateString('en-US', options);
}

function formatForecastDate(date) {
    const options = { weekday: 'short', month: 'short', day: 'numeric' };
    return date.toLocaleDateString('en-US', options);
}

function formatTime(timestamp) {
    const date = new Date(timestamp * 1000);
    return date.toLocaleTimeString('en-US', { 
        hour: '2-digit', 
        minute: '2-digit' 
    });
}

// Demo mode for testing without API key
if (API_KEY === 'YOUR_API_KEY_HERE') {
    console.warn('⚠️ API Key not configured! Using demo mode.');
    console.log('📝 Get your free API key from: https://openweathermap.org/api');
    
    // Override fetch functions with demo data
    window.fetchWeather = function(city) {
        showLoading();
        setTimeout(() => {
            hideLoading();
            displayDemoWeather(city);
        }, 1000);
    };
}

// Demo weather data
function displayDemoWeather(city = 'Demo City') {
    const demoData = {
        current: {
            name: city,
            sys: { country: 'XX', sunrise: Date.now() / 1000 - 3600, sunset: Date.now() / 1000 + 3600 },
            weather: [{ description: 'clear sky', icon: '01d' }],
            main: { temp: 22, feels_like: 21, humidity: 65, pressure: 1013 },
            wind: { speed: 3.5 }
        }
    };

    document.getElementById('locationName').textContent = `${demoData.current.name}, ${demoData.current.sys.country}`;
    document.getElementById('currentDate').textContent = formatDate(new Date());
    document.getElementById('weatherIcon').className = 'wi wi-day-sunny';
    document.getElementById('temperature').textContent = Math.round(demoData.current.main.temp);
    document.getElementById('weatherDescription').textContent = demoData.current.weather[0].description;
    document.getElementById('feelsLike').textContent = `${Math.round(demoData.current.main.feels_like)}°C`;
    document.getElementById('humidity').textContent = `${demoData.current.main.humidity}%`;
    document.getElementById('windSpeed').textContent = `${demoData.current.wind.speed} m/s`;
    document.getElementById('pressure').textContent = `${demoData.current.main.pressure} hPa`;
    document.getElementById('sunrise').textContent = formatTime(demoData.current.sys.sunrise);
    document.getElementById('sunset').textContent = formatTime(demoData.current.sys.sunset);
    document.getElementById('cloudProvider').textContent = 'Served from AWS (Demo Mode)';

    // Demo forecast
    const forecastContainer = document.getElementById('forecastCards');
    forecastContainer.innerHTML = '';
    const days = ['Mon, Jan 15', 'Tue, Jan 16', 'Wed, Jan 17', 'Thu, Jan 18', 'Fri, Jan 19'];
    const temps = [23, 21, 24, 20, 22];
    const icons = ['wi-day-sunny', 'wi-day-cloudy', 'wi-day-rain', 'wi-cloudy', 'wi-day-sunny'];
    const descs = ['clear sky', 'partly cloudy', 'light rain', 'cloudy', 'clear sky'];

    days.forEach((day, i) => {
        const card = document.createElement('div');
        card.className = 'forecast-card';
        card.innerHTML = `
            <div class="forecast-date">${day}</div>
            <i class="wi ${icons[i]} forecast-icon"></i>
            <div class="forecast-temp">${temps[i]}°C</div>
            <div class="forecast-desc">${descs[i]}</div>
        `;
        forecastContainer.appendChild(card);
    });

    weatherDisplay.classList.remove('hidden');
}
