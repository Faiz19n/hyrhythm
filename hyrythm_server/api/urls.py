from django.urls import path
from . import views

urlpatterns = [
    path('register/', views.register_player),
    path('login/', views.login_player),
    path('save_score/', views.save_score),
    path('update_settings/', views.update_settings),

    #HTML
    path('', views.web_index, name='web_index'),
    path('web_login/', views.web_login, name='web_login'),
    path('web_register/', views.web_register, name='web_register'),
    path('menu/', views.web_menu, name='web_menu'),
    path('leaderboard/', views.web_leaderboard, name='web_leaderboard'),
    path('settings/', views.web_settings, name='web_settings'),
    path('logout/', views.web_logout, name='web_logout'),

    #Godot API
    path('get_leaderboard/', views.api_get_leaderboard),
    path('get_history/', views.api_get_history),
    path('delete_account/', views.api_delete_account),
]